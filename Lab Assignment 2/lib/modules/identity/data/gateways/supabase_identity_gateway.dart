import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/cloud_auth_env.dart';
import '../../domain/contracts/identity_gateway.dart';
import '../../domain/models/identity_account.dart';

/// Production Supabase implementation of [IdentityGateway].
///
/// Uses a real [SupabaseClient] for Auth (`signUp`, `signInWithPassword`,
/// `resend`, `resetPasswordForEmail`, `updateUser`, `signOut`,
/// `onAuthStateChange`) and synchronizes profile records with `public.profiles`.
class SupabaseIdentityGateway implements IdentityGateway {
  SupabaseIdentityGateway({
    required CloudAuthEnv initialConfig,
    SupabaseClient? client,
  })  : _activeConfig = initialConfig,
        _client = client {
    _attachAuthListener();
  }

  static const String _prefRememberSession = 'kinetix_057_remember_session';
  static const String _prefRememberedEmail = 'kinetix_057_remembered_email';
  static const String _profilesTable = 'profiles';

  CloudAuthEnv _activeConfig;
  SupabaseClient? _client;
  StreamSubscription<AuthState>? _authSub;
  final StreamController<IdentityAccount?> _accountController =
      StreamController<IdentityAccount?>.broadcast();

  @override
  CloudAuthEnv get activeConfig => _activeConfig;

  @override
  bool get isConfigured => _activeConfig.isConfigured && _client != null;

  /// Bootstraps [SupabaseIdentityGateway] by resolving environment/local config
  /// and initializing [Supabase] when valid credentials are present.
  static Future<SupabaseIdentityGateway> initialize() async {
    final env = await CloudAuthEnv.resolve();
    SupabaseClient? client;
    if (env.isConfigured) {
      client = await _initSupabaseClient(env);
    }
    return SupabaseIdentityGateway(
      initialConfig: env,
      client: client,
    );
  }

  static Future<SupabaseClient> _initSupabaseClient(CloudAuthEnv env) async {
    try {
      await Supabase.instance.dispose();
    } catch (_) {
      // Supabase has not been initialized yet — expected on cold boot.
    }
    final instance = await Supabase.initialize(
      url: env.supabaseUrl,
      publishableKey: env.supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
    return instance.client;
  }

  void _attachAuthListener() {
    _authSub?.cancel();
    final client = _client;
    if (client == null) return;

    _authSub = client.auth.onAuthStateChange.listen((authState) async {
      final session = authState.session;
      final user = session?.user;
      if (user == null) {
        _accountController.add(null);
        return;
      }
      final remember = await getRememberSessionPreference();
      final hydrated = await _hydrateAccount(
        client: client,
        user: user,
        session: session,
        rememberSession: remember,
      );
      _accountController.add(hydrated);
    });
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (!_activeConfig.isConfigured || client == null) {
      throw const IdentityException(
        'Supabase is not configured yet. Tap "Cloud Config" to enter your '
        'Supabase Project URL & Public Anon Key, or launch with --dart-define.',
        code: 'not_configured',
        isNotConfigured: true,
      );
    }
    return client;
  }

  @override
  Stream<IdentityAccount?> watchAuthChanges() => _accountController.stream;

  @override
  Future<IdentityAccount?> restoreSession() async {
    final client = _client;
    if (!_activeConfig.isConfigured || client == null) {
      return null;
    }

    final session = client.auth.currentSession;
    final user = client.auth.currentUser;
    if (session == null || user == null) {
      return null;
    }

    final remember = await getRememberSessionPreference();
    if (!remember) {
      // User explicitly opted out of persistent sessions on previous sign-in.
      try {
        await client.auth.signOut();
      } catch (_) {}
      return null;
    }

    try {
      final refreshed = await client.auth.getUser();
      final activeUser = refreshed.user ?? user;
      return _hydrateAccount(
        client: client,
        user: activeUser,
        session: client.auth.currentSession ?? session,
        rememberSession: remember,
      );
    } catch (_) {
      // Offline fallback to cached session if user is still valid locally.
      return _hydrateAccount(
        client: client,
        user: user,
        session: session,
        rememberSession: remember,
      );
    }
  }

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
  }) async {
    final client = _requireClient();
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = (fullName ?? '').trim();

    try {
      final response = await client.auth.signUp(
        email: cleanEmail,
        password: password,
        emailRedirectTo: CloudAuthEnv.redirectUrl,
        data: cleanName.isNotEmpty ? {'full_name': cleanName} : null,
      );

      final user = response.user;
      if (user == null) {
        throw const IdentityException(
          'Registration could not be completed. Please try again.',
          code: 'signup_failed',
        );
      }

      // Supabase returns an empty identities array for existing emails when
      // email confirmation is enabled (anti-enumeration behavior).
      final identities = user.identities;
      if (identities != null && identities.isEmpty) {
        throw const IdentityException(
          'An account with this email address already exists. Please sign in '
          'or use Password Recovery.',
          code: 'user_already_exists',
          isDuplicateAccount: true,
        );
      }

      final session = response.session;
      if (session == null) {
        return SignUpOutcome(
          email: cleanEmail,
          requiresEmailVerification: true,
        );
      }

      await _upsertProfileRecord(
        client: client,
        userId: user.id,
        email: cleanEmail,
        fullName: cleanName,
      );

      final account = await _hydrateAccount(
        client: client,
        user: user,
        session: session,
        rememberSession: true,
      );

      return SignUpOutcome(
        email: cleanEmail,
        requiresEmailVerification: false,
        account: account,
      );
    } on IdentityException {
      rethrow;
    } catch (error) {
      throw _mapAuthException(error);
    }
  }

  @override
  Future<IdentityAccount> signIn({
    required String email,
    required String password,
    required bool rememberSession,
  }) async {
    final client = _requireClient();
    final cleanEmail = email.trim().toLowerCase();

    try {
      final response = await client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );

      final user = response.user;
      final session = response.session;
      if (user == null || session == null) {
        throw const IdentityException(
          'Unable to establish an authenticated session.',
          code: 'empty_session',
        );
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefRememberSession, rememberSession);
      if (rememberSession) {
        await prefs.setString(_prefRememberedEmail, cleanEmail);
      } else {
        await prefs.remove(_prefRememberedEmail);
      }

      return _hydrateAccount(
        client: client,
        user: user,
        session: session,
        rememberSession: rememberSession,
      );
    } on IdentityException {
      rethrow;
    } catch (error) {
      throw _mapAuthException(error);
    }
  }

  @override
  Future<void> resendVerificationEmail({required String email}) async {
    final client = _requireClient();
    final cleanEmail = email.trim().toLowerCase();

    try {
      await client.auth.resend(
        type: OtpType.signup,
        email: cleanEmail,
        emailRedirectTo: CloudAuthEnv.redirectUrl,
      );
    } catch (error) {
      throw _mapAuthException(error);
    }
  }

  @override
  Future<IdentityAccount?> refreshVerificationStatus() async {
    final client = _requireClient();

    try {
      if (client.auth.currentSession != null) {
        final refreshed = await client.auth.refreshSession();
        final user = refreshed.user ?? client.auth.currentUser;
        final session = refreshed.session ?? client.auth.currentSession;
        if (user != null &&
            session != null &&
            user.emailConfirmedAt != null) {
          final remember = await getRememberSessionPreference();
          return _hydrateAccount(
            client: client,
            user: user,
            session: session,
            rememberSession: remember,
          );
        }
      }
      return null;
    } catch (error) {
      throw _mapAuthException(error);
    }
  }

  @override
  Future<void> requestPasswordRecovery({required String email}) async {
    final client = _requireClient();
    final cleanEmail = email.trim().toLowerCase();

    try {
      await client.auth.resetPasswordForEmail(
        cleanEmail,
        redirectTo: CloudAuthEnv.redirectUrl,
      );
    } catch (error) {
      throw _mapAuthException(error);
    }
  }

  @override
  Future<IdentityAccount> updateProfile({
    required String fullName,
    String? department,
    String? bio,
  }) async {
    final client = _requireClient();
    final currentUser = client.auth.currentUser;
    final currentSession = client.auth.currentSession;

    if (currentUser == null || currentSession == null) {
      throw const IdentityException(
        'Your session has expired. Please sign in again.',
        code: 'unauthenticated',
      );
    }

    final cleanName = fullName.trim();
    final cleanDept = (department ?? '').trim();
    final cleanBio = (bio ?? '').trim();

    try {
      final updatedAuth = await client.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': cleanName,
            'department': cleanDept,
            'bio': cleanBio,
          },
        ),
      );

      final user = updatedAuth.user ?? currentUser;

      await _upsertProfileRecord(
        client: client,
        userId: user.id,
        email: user.email ?? '',
        fullName: cleanName,
        department: cleanDept,
        bio: cleanBio,
      );

      final remember = await getRememberSessionPreference();
      return _hydrateAccount(
        client: client,
        user: user,
        session: client.auth.currentSession ?? currentSession,
        rememberSession: remember,
      );
    } on IdentityException {
      rethrow;
    } catch (error) {
      throw _mapAuthException(error);
    }
  }

  @override
  Future<void> signOut() async {
    final client = _client;
    if (client == null) return;
    try {
      await client.auth.signOut();
    } catch (error) {
      throw _mapAuthException(error);
    }
  }

  @override
  Future<bool> getRememberSessionPreference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefRememberSession) ?? true;
  }

  @override
  Future<String?> getRememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefRememberedEmail);
  }

  @override
  Future<void> reconfigure(CloudAuthEnv env) async {
    await _authSub?.cancel();
    _authSub = null;
    _activeConfig = env;

    if (env.isConfigured) {
      _client = await _initSupabaseClient(env);
      _attachAuthListener();
    } else {
      _client = null;
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _accountController.close();
  }

  Future<void> _upsertProfileRecord({
    required SupabaseClient client,
    required String userId,
    required String email,
    required String fullName,
    String department = '',
    String bio = '',
  }) async {
    try {
      await client.from(_profilesTable).upsert({
        'id': userId,
        'email': email,
        'full_name': fullName,
        'department': department,
        'bio': bio,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } on PostgrestException {
      // Allow auth metadata to remain authoritative if SQL schema hasn't been
      // executed yet in a brand-new Supabase project.
    }
  }

  Future<IdentityAccount> _hydrateAccount({
    required SupabaseClient client,
    required User user,
    required Session? session,
    required bool rememberSession,
  }) async {
    final meta = user.userMetadata ?? const <String, dynamic>{};
    var fullName = (meta['full_name'] as String?) ?? '';
    var department = (meta['department'] as String?) ?? '';
    var bio = (meta['bio'] as String?) ?? '';
    DateTime? updatedAt;

    try {
      final row = await client
          .from(_profilesTable)
          .select('full_name, department, bio, updated_at')
          .eq('id', user.id)
          .maybeSingle();

      if (row != null) {
        final dbName = (row['full_name'] as String?)?.trim() ?? '';
        final dbDept = (row['department'] as String?)?.trim() ?? '';
        final dbBio = (row['bio'] as String?)?.trim() ?? '';
        if (dbName.isNotEmpty) fullName = dbName;
        if (dbDept.isNotEmpty) department = dbDept;
        if (dbBio.isNotEmpty) bio = dbBio;
        final rawUpdated = row['updated_at'] as String?;
        if (rawUpdated != null) {
          updatedAt = DateTime.tryParse(rawUpdated);
        }
      }
    } catch (_) {
      // Gracefully fall back to auth user metadata if profiles table is unavailable.
    }

    final createdAt = DateTime.tryParse(user.createdAt) ?? DateTime.now().toUtc();
    final lastSignInAt = user.lastSignInAt != null
        ? DateTime.tryParse(user.lastSignInAt!)
        : null;
    final expiresAt = session?.expiresAt != null
        ? DateTime.fromMillisecondsSinceEpoch(
            session!.expiresAt! * 1000,
            isUtc: true,
          )
        : null;

    return IdentityAccount(
      id: user.id,
      email: user.email ?? '',
      fullName: fullName,
      department: department,
      bio: bio,
      emailVerified: user.emailConfirmedAt != null,
      createdAt: createdAt,
      lastSignInAt: lastSignInAt,
      updatedAt: updatedAt,
      sessionExpiresAt: expiresAt,
      rememberSession: rememberSession,
    );
  }

  IdentityException _mapAuthException(Object error) {
    if (error is IdentityException) return error;

    if (error is AuthException) {
      final msg = error.message;
      final lower = msg.toLowerCase();
      final code = error.code?.toLowerCase() ?? '';

      if (code == 'email_not_confirmed' ||
          lower.contains('email not confirmed')) {
        return const IdentityException(
          'Your email address has not been confirmed yet. Check your inbox or '
          'resend the verification link.',
          code: 'email_not_confirmed',
          isUnconfirmedEmail: true,
        );
      }

      if (code == 'user_already_exists' ||
          lower.contains('already registered') ||
          lower.contains('already exists')) {
        return const IdentityException(
          'An account with this email address already exists. Please sign in '
          'instead.',
          code: 'user_already_exists',
          isDuplicateAccount: true,
        );
      }

      if (code == 'invalid_credentials' ||
          lower.contains('invalid login credentials') ||
          lower.contains('invalid email or password')) {
        return const IdentityException(
          'Invalid email or password. Double-check your credentials and try again.',
          code: 'invalid_credentials',
          isInvalidCredentials: true,
        );
      }

      if (code == 'over_email_send_rate_limit' ||
          lower.contains('rate limit') ||
          lower.contains('too many requests')) {
        return const IdentityException(
          'Email rate limit reached. Please wait a moment before requesting '
          'another security email.',
          code: 'rate_limited',
        );
      }

      if (code == 'weak_password' || lower.contains('weak password')) {
        return const IdentityException(
          'Password does not satisfy security policy. Use 8+ chars with mixed '
          'case, numbers, and symbols.',
          code: 'weak_password',
        );
      }

      return IdentityException(
        msg.isNotEmpty ? msg : 'Authentication request failed.',
        code: error.code,
      );
    }

    final rawErr = error.toString().toLowerCase();
    if (rawErr.contains('socketexception') ||
        rawErr.contains('failed host lookup') ||
        rawErr.contains('failed to fetch') ||
        rawErr.contains('xmlhttprequest') ||
        rawErr.contains('clientexception')) {
      return const IdentityException(
        'Unable to reach your Supabase server. Check your internet connection '
        'and verify the Project URL.',
        code: 'network_error',
        isNetworkError: true,
      );
    }

    return IdentityException(
      'Unexpected security error: ${error.toString()}',
      code: 'unknown',
    );
  }
}
