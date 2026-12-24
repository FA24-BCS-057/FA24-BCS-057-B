import '../../../../core/config/cloud_auth_env.dart';
import '../models/identity_account.dart';

/// Structured error thrown by [IdentityGateway] implementations.
class IdentityException implements Exception {
  const IdentityException(
    this.message, {
    this.code,
    this.isUnconfirmedEmail = false,
    this.isDuplicateAccount = false,
    this.isInvalidCredentials = false,
    this.isNotConfigured = false,
    this.isNetworkError = false,
  });

  final String message;
  final String? code;
  final bool isUnconfirmedEmail;
  final bool isDuplicateAccount;
  final bool isInvalidCredentials;
  final bool isNotConfigured;
  final bool isNetworkError;

  @override
  String toString() => 'IdentityException($code): $message';
}

/// Result returned when creating a new user account.
class SignUpOutcome {
  const SignUpOutcome({
    required this.email,
    required this.requiresEmailVerification,
    this.account,
  });

  final String email;
  final bool requiresEmailVerification;
  final IdentityAccount? account;
}

/// Abstract authentication & profile gateway contract for clean DI & testing.
abstract class IdentityGateway {
  CloudAuthEnv get activeConfig;

  bool get isConfigured => activeConfig.isConfigured;

  /// Stream of live authentication state transitions.
  Stream<IdentityAccount?> watchAuthChanges();

  /// Restores an existing persisted session on app launch.
  Future<IdentityAccount?> restoreSession();

  /// Registers a new account and triggers verification email if enabled.
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
  });

  /// Signs in with email & password and persists session preference.
  Future<IdentityAccount> signIn({
    required String email,
    required String password,
    required bool rememberSession,
  });

  /// Resends the signup verification email for [email].
  Future<void> resendVerificationEmail({required String email});

  /// Refreshes the current auth session to verify whether email confirmation completed.
  Future<IdentityAccount?> refreshVerificationStatus();

  /// Dispatches a real password reset email via Supabase Auth.
  Future<void> requestPasswordRecovery({required String email});

  /// Updates user profile metadata in both `auth.users` and `public.profiles`.
  Future<IdentityAccount> updateProfile({
    required String fullName,
    String? department,
    String? bio,
  });

  /// Signs out the active session cleanly.
  Future<void> signOut();

  /// Returns stored "Remember Session" user preference.
  Future<bool> getRememberSessionPreference();

  /// Returns last remembered email address if Remember Session was enabled.
  Future<String?> getRememberedEmail();

  /// Reconfigures the live cloud connection without restarting the binary.
  Future<void> reconfigure(CloudAuthEnv env);

  /// Releases streams and listeners.
  void dispose();
}
