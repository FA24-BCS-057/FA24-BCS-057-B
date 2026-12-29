import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class BiometricAvailability {
  final bool available;
  final List<String> methods;
  final String primaryMethod; // fingerprint | face_id | touch_id | windows_hello | none
  final String platform; // android | ios | windows | web
  final String message;

  const BiometricAvailability({
    required this.available,
    required this.methods,
    required this.primaryMethod,
    required this.platform,
    required this.message,
  });
}

class BiometricAuthOutcome {
  final bool authenticated;
  final String method;
  final String? errorCode;
  final String message;

  const BiometricAuthOutcome({
    required this.authenticated,
    required this.method,
    this.errorCode,
    required this.message,
  });
}

/// Cross-platform hardware biometric authentication bridge.
/// - Android: Invokes native Android BiometricPrompt (API 28+).
/// - iOS: Invokes native LocalAuthentication LAContext (Face ID / Touch ID).
/// - Windows/Web: Gracefully reports hardware availability and supports secure fallback.
/// NEVER collects, transmits, or stores raw fingerprint images or biometric templates!
class VotexBiometricService {
  static const _channel = MethodChannel('civic.votex/biometrics');

  String _currentPlatformName() {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.windows:
        return 'windows';
      default:
        return 'web';
    }
  }

  Future<BiometricAvailability> checkAvailability() async {
    final plat = _currentPlatformName();
    if (kIsWeb || (plat != 'android' && plat != 'ios')) {
      return BiometricAvailability(
        available: false,
        methods: const [],
        primaryMethod: 'none',
        platform: plat,
        message: plat == 'windows'
            ? 'Windows Hello hardware not bridged in this build; secure password/OTP fallback active.'
            : 'Device biometric hardware is not available on this platform; secure fallback active.',
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('checkAvailability');
      if (raw == null) {
        return BiometricAvailability(
          available: false,
          methods: const [],
          primaryMethod: 'none',
          platform: plat,
          message: 'Biometric capability check returned no response.',
        );
      }
      final methods = (raw['methods'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();
      return BiometricAvailability(
        available: raw['available'] == true,
        methods: methods,
        primaryMethod: raw['primaryMethod']?.toString() ?? 'none',
        platform: raw['platform']?.toString() ?? plat,
        message: raw['message']?.toString() ?? '',
      );
    } on PlatformException catch (e) {
      return BiometricAvailability(
        available: false,
        methods: const [],
        primaryMethod: 'none',
        platform: plat,
        message: e.message ?? 'Device biometrics unavailable.',
      );
    } catch (_) {
      return BiometricAvailability(
        available: false,
        methods: const [],
        primaryMethod: 'none',
        platform: plat,
        message: 'Biometric sensor unavailable on this device.',
      );
    }
  }

  Future<BiometricAuthOutcome> authenticate({
    String title = 'VOTEX Identity Confirmation',
    String subtitle = 'Verify using your device fingerprint or face unlock',
  }) async {
    final plat = _currentPlatformName();
    if (kIsWeb || (plat != 'android' && plat != 'ios')) {
      return const BiometricAuthOutcome(
        authenticated: false,
        method: 'none',
        errorCode: 'UNSUPPORTED_PLATFORM',
        message: 'Hardware biometrics unavailable on this platform. Use password fallback.',
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('authenticate', {
        'title': title,
        'subtitle': subtitle,
      });
      if (raw == null) {
        return const BiometricAuthOutcome(
          authenticated: false,
          method: 'none',
          errorCode: 'NO_RESPONSE',
          message: 'Biometric authentication did not complete.',
        );
      }
      return BiometricAuthOutcome(
        authenticated: raw['authenticated'] == true,
        method: raw['method']?.toString() ?? 'fingerprint',
        errorCode: raw['errorCode']?.toString(),
        message: raw['message']?.toString() ?? '',
      );
    } on PlatformException catch (e) {
      return BiometricAuthOutcome(
        authenticated: false,
        method: 'none',
        errorCode: e.code,
        message: e.message ?? 'Biometric authentication error.',
      );
    } catch (_) {
      return const BiometricAuthOutcome(
        authenticated: false,
        method: 'none',
        errorCode: 'UNKNOWN_ERROR',
        message: 'Unable to invoke device biometrics.',
      );
    }
  }
}
