import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kinetix_auth_057/app/kinetix_router_app.dart';
import 'package:kinetix_auth_057/core/config/cloud_auth_env.dart';
import 'package:kinetix_auth_057/core/validation/credential_validator.dart';
import 'package:kinetix_auth_057/modules/identity/domain/contracts/identity_gateway.dart';
import 'package:kinetix_auth_057/modules/identity/domain/models/identity_account.dart';
import 'package:kinetix_auth_057/modules/identity/presentation/state/identity_controller.dart';

/// Deterministic in-memory [IdentityGateway] simulating Supabase Auth + profiles.
class FakeIdentityGateway implements IdentityGateway {
  FakeIdentityGateway({
    this.requireEmailVerificationOnSignUp = true,
    IdentityAccount? seededAuthenticatedAccount,
  }) : _currentAccount = seededAuthenticatedAccount {
    if (seededAuthenticatedAccount != null) {
      _accounts[seededAuthenticatedAccount.email.toLowerCase()] =
          _StoredUserRecord(
        account: seededAuthenticatedAccount,
        password: 'SeededPassword!1',
      );
    }
  }

  final bool requireEmailVerificationOnSignUp;
  final Map<String, _StoredUserRecord> _accounts = {};
  final StreamController<IdentityAccount?> _authStream =
      StreamController<IdentityAccount?>.broadcast();

  IdentityAccount? _currentAccount;
  bool _rememberSession = true;
  String? _rememberedEmail;

  int resendCount = 0;
  int recoveryCount = 0;
  String? lastRecoveredEmail;
  int profileUpdateCount = 0;
  int signOutCount = 0;

  CloudAuthEnv _config = const CloudAuthEnv(
    supabaseUrl: 'https://kinetix-test-057.supabase.co',
    supabaseAnonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.test_public_key_057',
    source: CloudAuthSource.dartDefine,
  );

  void seedVerifiedUser({
    required String email,
    required String password,
    String fullName = 'Samiya Khan',
    String id = '57a4f21c-91b0-4d3e-8a09-fa24bcs05701',
    bool verified = true,
  }) {
    final cleanEmail = email.toLowerCase();
    _accounts[cleanEmail] = _StoredUserRecord(
      password: password,
      account: IdentityAccount(
        id: id,
        email: cleanEmail,
        fullName: fullName,
        department: 'BS Computer Science',
        bio: 'Mobile Engineering',
        emailVerified: verified,
        createdAt: DateTime.utc(2026, 3, 15, 10, 30),
        lastSignInAt: DateTime.utc(2026, 12, 6, 14, 15),
        rememberSession: true,
      ),
    );
  }

  @override
  CloudAuthEnv get activeConfig => _config;

  @override
  bool get isConfigured => _config.isConfigured;

  @override
  Stream<IdentityAccount?> watchAuthChanges() => _authStream.stream;

  @override
  Future<IdentityAccount?> restoreSession() async => _currentAccount;

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (_accounts.containsKey(cleanEmail)) {
      throw const IdentityException(
        'An account with this email address already exists. Please sign in '
        'instead.',
        code: 'user_already_exists',
        isDuplicateAccount: true,
      );
    }

    final account = IdentityAccount(
      id: '57e9d100-1122-4334-8556-fa24bcs05799',
      email: cleanEmail,
      fullName: (fullName ?? '').trim(),
      emailVerified: !requireEmailVerificationOnSignUp,
      createdAt: DateTime.utc(2026, 12, 6, 18, 0),
    );
    _accounts[cleanEmail] =
        _StoredUserRecord(account: account, password: password);

    if (requireEmailVerificationOnSignUp) {
      return SignUpOutcome(
        email: cleanEmail,
        requiresEmailVerification: true,
      );
    }

    _currentAccount = account;
    _authStream.add(account);
    return SignUpOutcome(
      email: cleanEmail,
      requiresEmailVerification: false,
      account: account,
    );
  }

  @override
  Future<IdentityAccount> signIn({
    required String email,
    required String password,
    required bool rememberSession,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final record = _accounts[cleanEmail];
    if (record == null || record.password != password) {
      throw const IdentityException(
        'Invalid email or password. Double-check your credentials and try again.',
        code: 'invalid_credentials',
        isInvalidCredentials: true,
      );
    }
    if (!record.account.emailVerified) {
      throw const IdentityException(
        'Your email address has not been confirmed yet. Check your inbox or '
        'resend the verification link.',
        code: 'email_not_confirmed',
        isUnconfirmedEmail: true,
      );
    }

    _rememberSession = rememberSession;
    _rememberedEmail = rememberSession ? cleanEmail : null;
    final hydrated = record.account.copyWith(
      rememberSession: rememberSession,
      lastSignInAt: DateTime.utc(2026, 12, 6, 19, 0),
    );
    _accounts[cleanEmail] =
        _StoredUserRecord(account: hydrated, password: record.password);
    _currentAccount = hydrated;
    _authStream.add(hydrated);
    return hydrated;
  }

  @override
  Future<void> resendVerificationEmail({required String email}) async {
    resendCount++;
  }

  @override
  Future<IdentityAccount?> refreshVerificationStatus() async {
    return _currentAccount?.emailVerified == true ? _currentAccount : null;
  }

  @override
  Future<void> requestPasswordRecovery({required String email}) async {
    recoveryCount++;
    lastRecoveredEmail = email.trim().toLowerCase();
  }

  @override
  Future<IdentityAccount> updateProfile({
    required String fullName,
    String? department,
    String? bio,
  }) async {
    final current = _currentAccount;
    if (current == null) {
      throw const IdentityException('Not authenticated.', code: 'unauthenticated');
    }
    profileUpdateCount++;
    final updated = current.copyWith(
      fullName: fullName.trim(),
      department: (department ?? '').trim(),
      bio: (bio ?? '').trim(),
      updatedAt: DateTime.utc(2026, 12, 6, 19, 30),
    );
    _currentAccount = updated;
    final existing = _accounts[current.email];
    if (existing != null) {
      _accounts[current.email] =
          _StoredUserRecord(account: updated, password: existing.password);
    }
    _authStream.add(updated);
    return updated;
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    _currentAccount = null;
    _authStream.add(null);
  }

  @override
  Future<bool> getRememberSessionPreference() async => _rememberSession;

  @override
  Future<String?> getRememberedEmail() async => _rememberedEmail;

  @override
  Future<void> reconfigure(CloudAuthEnv env) async {
    _config = env;
  }

  @override
  void dispose() {
    _authStream.close();
  }
}

class _StoredUserRecord {
  const _StoredUserRecord({
    required this.account,
    required this.password,
  });

  final IdentityAccount account;
  final String password;
}

Widget _buildTestApp({
  required FakeIdentityGateway gateway,
  required String initialRoute,
  int verifyCooldownSeconds = 0,
}) {
  return ProviderScope(
    overrides: [
      identityGatewayProvider.overrideWithValue(gateway),
    ],
    child: KinetixRouterApp(
      initialRoute: initialRoute,
      splashDuration: const Duration(milliseconds: 50),
      verifyCooldownSeconds: verifyCooldownSeconds,
    ),
  );
}

void _setMobileViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CredentialValidator & Arc Strength Scoring', () {
    test('validates emails accurately', () {
      expect(CredentialValidator.validateEmail(''), isNotNull);
      expect(CredentialValidator.validateEmail('invalid-email'), isNotNull);
      expect(CredentialValidator.validateEmail('samiya@comsats'), isNotNull);
      expect(
        CredentialValidator.validateEmail('samiya.057@comsats.edu.pk'),
        isNull,
      );
    });

    test('validates registration password policy & confirmation', () {
      expect(CredentialValidator.validateRegistrationPassword(''), isNotNull);
      expect(
        CredentialValidator.validateRegistrationPassword('short1!'),
        isNotNull,
      );
      expect(
        CredentialValidator.validateRegistrationPassword('lowercase1!'),
        isNotNull,
      );
      expect(
        CredentialValidator.validateRegistrationPassword('NoNumber!'),
        isNotNull,
      );
      expect(
        CredentialValidator.validateRegistrationPassword('NoSymbol123'),
        isNotNull,
      );
      expect(
        CredentialValidator.validateRegistrationPassword('Kinetix#057'),
        isNull,
      );
      expect(
        CredentialValidator.validateConfirmPassword('Mismatch#1', 'Kinetix#057'),
        isNotNull,
      );
      expect(
        CredentialValidator.validateConfirmPassword(
          'Kinetix#057',
          'Kinetix#057',
        ),
        isNull,
      );
    });

    test('scores ArcStrengthDial tiers from Empty to Fortress', () {
      final empty = CredentialValidator.evaluatePassword('');
      expect(empty.tier, PasswordStrengthTier.empty);
      expect(empty.score, 0.0);

      final weak = CredentialValidator.evaluatePassword('abc');
      expect(weak.tier, PasswordStrengthTier.weak);
      expect(weak.meetsPolicy, isFalse);

      final fair = CredentialValidator.evaluatePassword('abcdef12');
      expect(fair.tier, PasswordStrengthTier.fair);

      final strong = CredentialValidator.evaluatePassword('Kinetix#9');
      expect(strong.tier, PasswordStrengthTier.strong);
      expect(strong.meetsPolicy, isTrue);

      final fortress = CredentialValidator.evaluatePassword('KinetixAuth#057!');
      expect(fortress.tier, PasswordStrengthTier.fortress);
      expect(fortress.score, 1.0);
      expect(fortress.meetsPolicy, isTrue);
    });

    test('CloudAuthEnv rejects placeholders and service_role keys', () {
      expect(
        CloudAuthEnv.isValidSupabaseUrl('https://your-project-ref.supabase.co'),
        isFalse,
      );
      expect(
        CloudAuthEnv.isValidSupabaseUrl('https://abcxyz123.supabase.co'),
        isTrue,
      );
      expect(
        CloudAuthEnv.isValidPublicAnonKey('service_role_secret_123456789012345'),
        isFalse,
      );
      expect(
        CloudAuthEnv.isValidPublicAnonKey('eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9'),
        isTrue,
      );
    });
  });

  group('KinetixAuth 057 Widget Flows', () {
    testWidgets(
      'WelcomeIntroView linear progress advances through 3 panels to Register',
      (tester) async {
        _setMobileViewport(tester);
        final gateway = FakeIdentityGateway();

        await tester.pumpWidget(
          _buildTestApp(
            gateway: gateway,
            initialRoute: KinetixRoutes.welcome,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('01 / VAULT ARCHITECTURE'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('02 / VERIFIED PROVISIONING'), findsOneWidget);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('03 / DIGITAL PASSPORT'), findsOneWidget);
        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();

        expect(find.text('Create Account'), findsOneWidget);
      },
    );

    testWidgets(
      'Registration updates ArcStrengthDial and routes to Email Confirmation',
      (tester) async {
        _setMobileViewport(tester);
        final gateway = FakeIdentityGateway(
          requireEmailVerificationOnSignUp: true,
        );

        await tester.pumpWidget(
          _buildTestApp(
            gateway: gateway,
            initialRoute: KinetixRoutes.register,
            verifyCooldownSeconds: 0,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Create Account'), findsOneWidget);
        expect(find.text('EMPTY'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('register_name_field')),
          'Samiya Khan',
        );
        await tester.enterText(
          find.byKey(const Key('register_email_field')),
          'samiya057@comsats.edu.pk',
        );
        await tester.enterText(
          find.byKey(const Key('register_password_field')),
          'KinetixVault#057',
        );
        await tester.pumpAndSettle();

        // Arc dial updates to FORTRESS & 5/5 MET
        expect(find.text('FORTRESS'), findsOneWidget);
        expect(find.text('5/5 MET'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('register_confirm_password_field')),
          'KinetixVault#057',
        );

        final termsCheckbox = find.byKey(const Key('register_terms_checkbox'));
        await tester.ensureVisible(termsCheckbox);
        await tester.tap(termsCheckbox);
        await tester.pumpAndSettle();

        final submitBtn = find.byKey(const Key('register_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        // Verify Email screen with registered email in monospace pill
        expect(find.text('Verify Your Inbox'), findsOneWidget);
        expect(find.text('samiya057@comsats.edu.pk'), findsOneWidget);

        // Resend verification email triggers real gateway call
        final resendBtn = find.byKey(const Key('verify_resend_button'));
        await tester.ensureVisible(resendBtn);
        await tester.tap(resendBtn);
        await tester.pump();
        expect(gateway.resendCount, 1);

        // Dismiss toast snackbar completely before tapping bottom button
        ScaffoldMessenger.of(
          tester.element(find.byKey(const Key('verify_back_to_signin_button'))),
        ).clearSnackBars();
        await tester.pumpAndSettle();

        final backBtn = find.byKey(const Key('verify_back_to_signin_button'));
        await tester.ensureVisible(backBtn);
        await tester.tap(backBtn);
        await tester.pumpAndSettle();
        expect(find.text('Welcome Back'), findsOneWidget);
      },
    );

    testWidgets(
      'Duplicate registration shows clear inline error banner',
      (tester) async {
        _setMobileViewport(tester);
        final gateway = FakeIdentityGateway();
        gateway.seedVerifiedUser(
          email: 'existing057@comsats.edu.pk',
          password: 'KinetixVault#057',
        );

        await tester.pumpWidget(
          _buildTestApp(
            gateway: gateway,
            initialRoute: KinetixRoutes.register,
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('register_email_field')),
          'existing057@comsats.edu.pk',
        );
        await tester.enterText(
          find.byKey(const Key('register_password_field')),
          'KinetixVault#057',
        );
        await tester.enterText(
          find.byKey(const Key('register_confirm_password_field')),
          'KinetixVault#057',
        );

        final termsCheckbox = find.byKey(const Key('register_terms_checkbox'));
        await tester.ensureVisible(termsCheckbox);
        await tester.tap(termsCheckbox);
        await tester.pumpAndSettle();

        final submitBtn = find.byKey(const Key('register_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.textContaining('already exists'), findsOneWidget);
        expect(find.text('Create Account'), findsOneWidget);
      },
    );

    testWidgets(
      'Login rejects invalid credentials and grants access to Passport on valid credentials',
      (tester) async {
        _setMobileViewport(tester);
        final gateway = FakeIdentityGateway();
        gateway.seedVerifiedUser(
          email: 'samiya@comsats.edu.pk',
          password: 'KinetixVault#057',
          fullName: 'Samiya',
        );

        await tester.pumpWidget(
          _buildTestApp(
            gateway: gateway,
            initialRoute: KinetixRoutes.signIn,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Invalid password
        await tester.enterText(
          find.byKey(const Key('signin_email_field')),
          'samiya@comsats.edu.pk',
        );
        await tester.enterText(
          find.byKey(const Key('signin_password_field')),
          'WrongPass!999',
        );
        final signInBtn = find.byKey(const Key('signin_submit_button'));
        await tester.ensureVisible(signInBtn);
        await tester.tap(signInBtn);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('signin_error_banner')), findsOneWidget);
        expect(find.textContaining('Invalid email or password'), findsOneWidget);

        // 2. Valid password -> Digital Identity Passport Dashboard
        await tester.enterText(
          find.byKey(const Key('signin_password_field')),
          'KinetixVault#057',
        );
        await tester.ensureVisible(signInBtn);
        await tester.tap(signInBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('digital_identity_passport_card')),
          findsOneWidget,
        );
        expect(find.text('Welcome, Samiya'), findsOneWidget);
        expect(find.text('samiya@comsats.edu.pk'), findsOneWidget);
        expect(find.text('VERIFIED'), findsOneWidget);
      },
    );

    testWidgets(
      'Forgot Password dispatches resetPasswordForEmail and displays confirmation banner',
      (tester) async {
        _setMobileViewport(tester);
        final gateway = FakeIdentityGateway();

        await tester.pumpWidget(
          _buildTestApp(
            gateway: gateway,
            initialRoute: KinetixRoutes.signIn,
          ),
        );
        await tester.pumpAndSettle();

        final forgotBtn = find.byKey(const Key('signin_forgot_password_button'));
        await tester.ensureVisible(forgotBtn);
        await tester.tap(forgotBtn);
        await tester.pumpAndSettle();

        expect(find.text('Recover Password'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('recover_email_field')),
          'samiya@comsats.edu.pk',
        );
        final submitBtn = find.byKey(const Key('recover_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(gateway.recoveryCount, 1);
        expect(gateway.lastRecoveredEmail, 'samiya@comsats.edu.pk');
        expect(
          find.byKey(const Key('recover_confirmation_banner')),
          findsOneWidget,
        );
        expect(find.text('Recovery Link Dispatched'), findsOneWidget);
      },
    );

    testWidgets(
      'Unauthorized access to /home is strictly blocked by ProtectedWorkspaceGate',
      (tester) async {
        _setMobileViewport(tester);
        final gateway = FakeIdentityGateway();

        await tester.pumpWidget(
          _buildTestApp(
            gateway: gateway,
            initialRoute: KinetixRoutes.home,
          ),
        );
        await tester.pumpAndSettle();

        // Digital Identity Passport must NOT be rendered
        expect(
          find.byKey(const Key('digital_identity_passport_card')),
          findsNothing,
        );
        // Guarded redirect to Sign In with warning notice
        expect(find.byKey(const Key('route_guard_banner')), findsOneWidget);
        expect(find.text('Welcome Back'), findsOneWidget);
      },
    );

    testWidgets(
      'Authenticated user can update Account Profile via segmented control and sign out securely',
      (tester) async {
        _setMobileViewport(tester);
        final seeded = IdentityAccount(
          id: '57a4f21c-91b0-4d3e-8a09-fa24bcs05701',
          email: 'samiya@comsats.edu.pk',
          fullName: 'Samiya',
          department: 'CS',
          bio: 'Initial Bio',
          emailVerified: true,
          createdAt: DateTime.utc(2026, 3, 15, 10, 30),
          lastSignInAt: DateTime.utc(2026, 12, 6, 18, 0),
        );
        final gateway = FakeIdentityGateway(seededAuthenticatedAccount: seeded);

        await tester.pumpWidget(
          _buildTestApp(
            gateway: gateway,
            initialRoute: KinetixRoutes.splash,
          ),
        );
        // Wait for splash bootstrap to route directly to Home
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('digital_identity_passport_card')),
          findsOneWidget,
        );

        // Switch top segmented control to Account Profile
        await tester.tap(find.byKey(const Key('segment_account_profile')));
        await tester.pumpAndSettle();

        final nameField = find.byKey(const Key('profile_fullname_field'));
        await tester.ensureVisible(nameField);
        await tester.enterText(nameField, 'Samiya Tariq');

        final deptField = find.byKey(const Key('profile_department_field'));
        await tester.ensureVisible(deptField);
        await tester.enterText(deptField, 'BS Computer Science — Section B');

        final saveBtn = find.byKey(const Key('profile_save_button'));
        await tester.ensureVisible(saveBtn);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(gateway.profileUpdateCount, 1);
        expect(find.text('Welcome, Samiya Tariq'), findsOneWidget);

        // Sign out via top app bar logout button + confirmation dialog
        await tester.tap(find.byKey(const Key('home_logout_icon_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('home_confirm_logout_button')));
        await tester.pumpAndSettle();

        expect(gateway.signOutCount, 1);
        expect(find.text('Welcome Back'), findsOneWidget);
        expect(
          find.byKey(const Key('digital_identity_passport_card')),
          findsNothing,
        );
      },
    );
  });
}
