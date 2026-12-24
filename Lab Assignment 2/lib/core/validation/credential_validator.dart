/// Password strength tier mapped to the Circular Arc Password Strength Gauge.
enum PasswordStrengthTier {
  empty,
  weak,
  fair,
  strong,
  fortress,
}

/// Live password strength evaluation report consumed by the registration UI.
class PasswordStrengthReport {
  const PasswordStrengthReport({
    required this.score,
    required this.tier,
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.hasSpecialChar,
    required this.hasExtendedLength,
  });

  /// Normalized strength value in `[0.0, 1.0]`.
  final double score;
  final PasswordStrengthTier tier;
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasDigit;
  final bool hasSpecialChar;
  final bool hasExtendedLength;

  String get label {
    switch (tier) {
      case PasswordStrengthTier.empty:
        return 'Empty';
      case PasswordStrengthTier.weak:
        return 'Weak';
      case PasswordStrengthTier.fair:
        return 'Fair';
      case PasswordStrengthTier.strong:
        return 'Strong';
      case PasswordStrengthTier.fortress:
        return 'Fortress';
    }
  }

  int get metCoreCriteriaCount {
    var count = 0;
    if (hasMinLength) count++;
    if (hasUppercase) count++;
    if (hasLowercase) count++;
    if (hasDigit) count++;
    if (hasSpecialChar) count++;
    return count;
  }

  bool get meetsPolicy =>
      hasMinLength &&
      hasUppercase &&
      hasLowercase &&
      hasDigit &&
      hasSpecialChar;
}

/// Centralized validation & password strength engine for KinetixAuth 057.
class CredentialValidator {
  const CredentialValidator._();

  static final RegExp _emailPattern = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)+$",
  );

  static final RegExp _upperPattern = RegExp(r'[A-Z]');
  static final RegExp _lowerPattern = RegExp(r'[a-z]');
  static final RegExp _digitPattern = RegExp(r'[0-9]');
  static final RegExp _specialPattern =
      RegExp(r'''[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\\/~`;']''');

  static String? validateEmail(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Email address is required.';
    }
    if (trimmed.length > 254 || !_emailPattern.hasMatch(trimmed)) {
      return 'Enter a valid email address (e.g. name@domain.com).';
    }
    return null;
  }

  static String? validateLoginPassword(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Password is required.';
    }
    if (raw.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String? validateRegistrationPassword(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Create a password to secure your identity.';
    }
    final report = evaluatePassword(raw);
    if (!report.hasMinLength) {
      return 'Use at least 8 characters.';
    }
    if (!report.hasUppercase) {
      return 'Add at least one uppercase letter (A-Z).';
    }
    if (!report.hasLowercase) {
      return 'Add at least one lowercase letter (a-z).';
    }
    if (!report.hasDigit) {
      return 'Include at least one numeric digit (0-9).';
    }
    if (!report.hasSpecialChar) {
      return 'Include at least one symbol (e.g. !@#\$%).';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String original) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Confirm your password.';
    }
    if (raw != original) {
      return 'Passwords do not match.';
    }
    return null;
  }

  static String? validateOptionalFullName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.length < 2) {
      return 'Full name must be at least 2 characters.';
    }
    if (trimmed.length > 80) {
      return 'Full name must be 80 characters or fewer.';
    }
    return null;
  }

  static String? validateProfileFullName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Display name cannot be empty.';
    }
    if (trimmed.length < 2) {
      return 'Display name must be at least 2 characters.';
    }
    if (trimmed.length > 80) {
      return 'Display name must be 80 characters or fewer.';
    }
    return null;
  }

  /// Evaluates password entropy & policy coverage for [ArcStrengthDial].
  static PasswordStrengthReport evaluatePassword(String password) {
    if (password.isEmpty) {
      return const PasswordStrengthReport(
        score: 0.0,
        tier: PasswordStrengthTier.empty,
        hasMinLength: false,
        hasUppercase: false,
        hasLowercase: false,
        hasDigit: false,
        hasSpecialChar: false,
        hasExtendedLength: false,
      );
    }

    final hasMinLength = password.length >= 8;
    final hasExtendedLength = password.length >= 12;
    final hasUppercase = _upperPattern.hasMatch(password);
    final hasLowercase = _lowerPattern.hasMatch(password);
    final hasDigit = _digitPattern.hasMatch(password);
    final hasSpecialChar = _specialPattern.hasMatch(password);

    var points = 0.0;
    if (password.length >= 6) points += 0.12;
    if (hasMinLength) points += 0.18;
    if (hasExtendedLength) points += 0.15;
    if (hasUppercase) points += 0.14;
    if (hasLowercase) points += 0.13;
    if (hasDigit) points += 0.14;
    if (hasSpecialChar) points += 0.14;

    final clampedScore = points.clamp(0.0, 1.0);
    final PasswordStrengthTier tier;

    if (clampedScore < 0.40 || !hasMinLength) {
      tier = PasswordStrengthTier.weak;
    } else if (clampedScore < 0.72) {
      tier = PasswordStrengthTier.fair;
    } else if (clampedScore < 0.92) {
      tier = PasswordStrengthTier.strong;
    } else {
      tier = PasswordStrengthTier.fortress;
    }

    return PasswordStrengthReport(
      score: clampedScore,
      tier: tier,
      hasMinLength: hasMinLength,
      hasUppercase: hasUppercase,
      hasLowercase: hasLowercase,
      hasDigit: hasDigit,
      hasSpecialChar: hasSpecialChar,
      hasExtendedLength: hasExtendedLength,
    );
  }
}
