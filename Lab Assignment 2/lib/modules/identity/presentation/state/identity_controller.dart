import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/config/cloud_auth_env.dart';
import '../../domain/contracts/identity_gateway.dart';
import '../../domain/models/identity_account.dart';

/// Top-level authentication & session lifecycle status for KinetixAuth 057.
enum IdentityStatus {
  initializing,
  onboarding,
  unauthenticated,
  awaitingVerification,
  authenticated,
}

/// Immutable state managed by [IdentityController].
class IdentityState {
  const IdentityState({
    required this.status,
    required this.isCloudConfigured,
    required this.cloudSourceLabel,
    required this.cloudHostLabel,
    this.account,
    this.pendingVerificationEmail,
    this.isBusy = false,
    this.errorMessage,
    this.unconfirmedEmailHint,
    this.rememberSession = true,
    this.rememberedEmail,
  });

  final IdentityStatus status;
  final bool isCloudConfigured;
  final String cloudSourceLabel;
  final String cloudHostLabel;
  final IdentityAccount? account;
  final String? pendingVerificationEmail;
  final bool isBusy;
  final String? errorMessage;
  final String? unconfirmedEmailHint;
  final bool rememberSession;
  final String? rememberedEmail;

  bool get isAuthenticated =>
      status == IdentityStatus.authenticated && account != null;

  IdentityState copyWith({
    IdentityStatus? status,
    bool? isCloudConfigured,
    String? cloudSourceLabel,
    String? cloudHostLabel,
    IdentityAccount? account,
    bool clearAccount = false,
    String? pendingVerificationEmail,
    bool clearPendingEmail = false,
    bool? isBusy,
    String? errorMessage,
    bool clearError = false,
    String? unconfirmedEmailHint,
    bool clearUnconfirmedHint = false,
    bool? rememberSession,
    String? rememberedEmail,
    bool clearRememberedEmail = false,
  }) {
    return IdentityState(
      status: status ?? this.status,
      isCloudConfigured: isCloudConfigured ?? this.isCloudConfigured,
      cloudSourceLabel: cloudSourceLabel ?? this.cloudSourceLabel,
      cloudHostLabel: cloudHostLabel ?? this.cloudHostLabel,
      account: clearAccount ? null : (account ?? this.account),
      pendingVerificationEmail: clearPendingEmail
          ? null
          : (pendingVerificationEmail ?? this.pendingVerificationEmail),
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      unconfirmedEmailHint: clearUnconfirmedHint
          ? null
          : (unconfirmedEmailHint ?? this.unconfirmedEmailHint),
      rememberSession: rememberSession ?? this.rememberSession,
      rememberedEmail: clearRememberedEmail
          ? null
          : (rememberedEmail ?? this.rememberedEmail),
    );
  }
}

/// Action result returned to views for clean navigation & snackbar coordination.
class IdentityActionOutcome {
  const IdentityActionOutcome({
    required this.success,
    this.message,
    this.requiresEmailVerification = false,
    this.isUnconfirmedEmail = false,
    this.isDuplicateAccount = false,
    this.isNotConfigured = false,
  });

  final bool success;
  final String? message;
  final bool requiresEmailVerification;
  final bool isUnconfirmedEmail;
  final bool isDuplicateAccount;
  final bool isNotConfigured;
}

/// Riverpod provider holding the active [IdentityGateway] implementation.
/// Overridden in `main.dart` with [SupabaseIdentityGateway] and in tests with a fake.
final identityGatewayProvider = Provider<IdentityGateway>((ref) {
  throw UnimplementedError(
    'identityGatewayProvider must be overridden in ProviderScope.',
  );
});

/// Main authentication & session state notifier provider.
final identityControllerProvider =
    StateNotifierProvider<IdentityController, IdentityState>((ref) {
  final gateway = ref.watch(identityGatewayProvider);
  return IdentityController(gateway);
});

class IdentityController extends StateNotifier<IdentityState> {
  IdentityController(this._gateway)
      : super(
          IdentityState(
            status: IdentityStatus.initializing,
            isCloudConfigured: _gateway.isConfigured,
            cloudSourceLabel: _gateway.activeConfig.sourceLabel,
            cloudHostLabel: _gateway.activeConfig.hostLabel,
          ),
        ) {
    _authSub = _gateway.watchAuthChanges().listen(_onAuthStreamEvent);
  }

  static const String _prefOnboardingSeen = 'kinetix_057_onboarding_seen';

  final IdentityGateway _gateway;
  StreamSubscription<IdentityAccount?>? _authSub;

  CloudAuthEnv get activeConfig => _gateway.activeConfig;

  void _onAuthStreamEvent(IdentityAccount? account) {
    if (account != null) {
      state = state.copyWith(
        status: IdentityStatus.authenticated,
        account: account,
        clearPendingEmail: true,
        clearError: true,
        clearUnconfirmedHint: true,
      );
    } else if (state.status == IdentityStatus.authenticated) {
      state = state.copyWith(
        status: IdentityStatus.unauthenticated,
        clearAccount: true,
      );
    }
  }

  /// Checks persisted session & onboarding completion during launch splash.
  Future<IdentityStatus> bootstrap() async {
    final remember = await _gateway.getRememberSessionPreference();
    final rememberedEmail = await _gateway.getRememberedEmail();
    final restored = await _gateway.restoreSession();

    if (restored != null) {
      state = state.copyWith(
        status: IdentityStatus.authenticated,
        account: restored,
        rememberSession: remember,
        rememberedEmail: rememberedEmail,
        isCloudConfigured: _gateway.isConfigured,
        cloudSourceLabel: _gateway.activeConfig.sourceLabel,
        cloudHostLabel: _gateway.activeConfig.hostLabel,
        clearError: true,
      );
      return IdentityStatus.authenticated;
    }

    final prefs = await SharedPreferences.getInstance();
    final onboardingSeen = prefs.getBool(_prefOnboardingSeen) ?? false;
    final nextStatus = onboardingSeen
        ? IdentityStatus.unauthenticated
        : IdentityStatus.onboarding;

    state = state.copyWith(
      status: nextStatus,
      clearAccount: true,
      rememberSession: remember,
      rememberedEmail: rememberedEmail,
      isCloudConfigured: _gateway.isConfigured,
      cloudSourceLabel: _gateway.activeConfig.sourceLabel,
      cloudHostLabel: _gateway.activeConfig.hostLabel,
      clearError: true,
    );
    return nextStatus;
  }

  Future<void> markOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefOnboardingSeen, true);
    if (state.status == IdentityStatus.onboarding) {
      state = state.copyWith(status: IdentityStatus.unauthenticated);
    }
  }

  void setRememberSession(bool value) {
    state = state.copyWith(rememberSession: value);
  }

  void clearError() {
    state = state.copyWith(clearError: true, clearUnconfirmedHint: true);
  }

  void openPendingVerification(String email) {
    state = state.copyWith(
      status: IdentityStatus.awaitingVerification,
      pendingVerificationEmail: email.trim().toLowerCase(),
      clearError: true,
      clearUnconfirmedHint: true,
    );
  }

  Future<IdentityActionOutcome> register({
    required String email,
    required String password,
    String? fullName,
  }) async {
    state = state.copyWith(
      isBusy: true,
      clearError: true,
      clearUnconfirmedHint: true,
    );

    try {
      final outcome = await _gateway.signUp(
        email: email,
        password: password,
        fullName: fullName,
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefOnboardingSeen, true);

      if (outcome.requiresEmailVerification || outcome.account == null) {
        state = state.copyWith(
          status: IdentityStatus.awaitingVerification,
          pendingVerificationEmail: outcome.email,
          isBusy: false,
          clearAccount: true,
        );
        return IdentityActionOutcome(
          success: true,
          requiresEmailVerification: true,
          message: 'Verification link dispatched to ${outcome.email}.',
        );
      }

      state = state.copyWith(
        status: IdentityStatus.authenticated,
        account: outcome.account,
        isBusy: false,
        clearPendingEmail: true,
      );
      return const IdentityActionOutcome(
        success: true,
        requiresEmailVerification: false,
        message: 'Identity created and verified.',
      );
    } on IdentityException catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: e.message,
      );
      return IdentityActionOutcome(
        success: false,
        message: e.message,
        isDuplicateAccount: e.isDuplicateAccount,
        isNotConfigured: e.isNotConfigured,
      );
    } catch (e) {
      final msg = 'Registration failed: $e';
      state = state.copyWith(isBusy: false, errorMessage: msg);
      return IdentityActionOutcome(success: false, message: msg);
    }
  }

  Future<IdentityActionOutcome> signIn({
    required String email,
    required String password,
    required bool rememberSession,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    state = state.copyWith(
      isBusy: true,
      rememberSession: rememberSession,
      clearError: true,
      clearUnconfirmedHint: true,
    );

    try {
      final account = await _gateway.signIn(
        email: cleanEmail,
        password: password,
        rememberSession: rememberSession,
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefOnboardingSeen, true);

      state = state.copyWith(
        status: IdentityStatus.authenticated,
        account: account,
        rememberSession: rememberSession,
        rememberedEmail: rememberSession ? cleanEmail : null,
        clearRememberedEmail: !rememberSession,
        clearPendingEmail: true,
        isBusy: false,
      );

      return const IdentityActionOutcome(
        success: true,
        message: 'Signed in securely.',
      );
    } on IdentityException catch (e) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: e.message,
        unconfirmedEmailHint: e.isUnconfirmedEmail ? cleanEmail : null,
      );
      return IdentityActionOutcome(
        success: false,
        message: e.message,
        isUnconfirmedEmail: e.isUnconfirmedEmail,
        isNotConfigured: e.isNotConfigured,
      );
    } catch (e) {
      final msg = 'Sign in failed: $e';
      state = state.copyWith(isBusy: false, errorMessage: msg);
      return IdentityActionOutcome(success: false, message: msg);
    }
  }

  Future<IdentityActionOutcome> resendVerificationEmail(String email) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _gateway.resendVerificationEmail(email: email);
      state = state.copyWith(isBusy: false);
      return IdentityActionOutcome(
        success: true,
        message: 'Fresh confirmation link sent to $email.',
      );
    } on IdentityException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return IdentityActionOutcome(
        success: false,
        message: e.message,
        isNotConfigured: e.isNotConfigured,
      );
    }
  }

  Future<IdentityActionOutcome> checkVerificationStatus() async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final verifiedAccount = await _gateway.refreshVerificationStatus();
      if (verifiedAccount != null && verifiedAccount.emailVerified) {
        state = state.copyWith(
          status: IdentityStatus.authenticated,
          account: verifiedAccount,
          clearPendingEmail: true,
          isBusy: false,
        );
        return const IdentityActionOutcome(
          success: true,
          message: 'Email verified! Launching your Identity Passport.',
        );
      }

      state = state.copyWith(isBusy: false);
      return const IdentityActionOutcome(
        success: false,
        message:
            'Verification not detected yet. Open the confirmation link in your '
            'email inbox, then tap Sign In.',
      );
    } on IdentityException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return IdentityActionOutcome(success: false, message: e.message);
    }
  }

  Future<IdentityActionOutcome> requestPasswordRecovery(String email) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _gateway.requestPasswordRecovery(email: email);
      state = state.copyWith(isBusy: false);
      return IdentityActionOutcome(
        success: true,
        message: 'Password recovery instructions sent to ${email.trim()}.',
      );
    } on IdentityException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return IdentityActionOutcome(
        success: false,
        message: e.message,
        isNotConfigured: e.isNotConfigured,
      );
    }
  }

  Future<IdentityActionOutcome> updateProfile({
    required String fullName,
    String? department,
    String? bio,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final updated = await _gateway.updateProfile(
        fullName: fullName,
        department: department,
        bio: bio,
      );
      state = state.copyWith(
        account: updated,
        isBusy: false,
      );
      return const IdentityActionOutcome(
        success: true,
        message: 'Account profile synchronized with Supabase.',
      );
    } on IdentityException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return IdentityActionOutcome(success: false, message: e.message);
    }
  }

  Future<IdentityActionOutcome> signOut() async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _gateway.signOut();
      state = state.copyWith(
        status: IdentityStatus.unauthenticated,
        clearAccount: true,
        clearPendingEmail: true,
        isBusy: false,
      );
      return const IdentityActionOutcome(
        success: true,
        message: 'Signed out cleanly.',
      );
    } on IdentityException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return IdentityActionOutcome(success: false, message: e.message);
    }
  }

  /// Applies a user-supplied runtime Supabase configuration persisted locally.
  Future<IdentityActionOutcome> saveRuntimeCloudConfig({
    required String url,
    required String anonKey,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final env = await CloudAuthEnv.saveLocalOverride(
        url: url,
        anonKey: anonKey,
      );
      await _gateway.reconfigure(env);
      state = state.copyWith(
        isBusy: false,
        isCloudConfigured: _gateway.isConfigured,
        cloudSourceLabel: _gateway.activeConfig.sourceLabel,
        cloudHostLabel: _gateway.activeConfig.hostLabel,
      );
      return IdentityActionOutcome(
        success: true,
        message: 'Connected to ${env.hostLabel}.',
      );
    } catch (e) {
      final msg = 'Could not initialize Supabase client: $e';
      state = state.copyWith(isBusy: false, errorMessage: msg);
      return IdentityActionOutcome(success: false, message: msg);
    }
  }

  /// Removes any saved local override and reverts to `--dart-define`.
  Future<IdentityActionOutcome> clearRuntimeCloudConfig() async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final env = await CloudAuthEnv.clearLocalOverride();
      await _gateway.reconfigure(env);
      state = state.copyWith(
        isBusy: false,
        isCloudConfigured: _gateway.isConfigured,
        cloudSourceLabel: _gateway.activeConfig.sourceLabel,
        cloudHostLabel: _gateway.activeConfig.hostLabel,
      );
      return const IdentityActionOutcome(
        success: true,
        message: 'Local override cleared.',
      );
    } catch (e) {
      final msg = 'Failed to clear local config: $e';
      state = state.copyWith(isBusy: false, errorMessage: msg);
      return IdentityActionOutcome(success: false, message: msg);
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
