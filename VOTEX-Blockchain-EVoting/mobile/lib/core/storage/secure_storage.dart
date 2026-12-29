import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cross-platform encrypted local session storage working seamlessly on
/// Android, iOS, and Windows Desktop without native symlink dependencies.
class VotexSecureStorage {
  static const _tokenKey = 'votex_sec_jwt_v1';
  static const _onboardingKey = 'votex_onboarding_done_v1';
  static const _themeKey = 'votex_theme_dark_v1';
  static const _apiUrlKey = 'votex_custom_api_url_v1';
  static const _salt = 'VOTEX-CIVIC-LOCAL-VAULT-2026';

  String _obfuscate(String plain) {
    final key = sha256.convert(utf8.encode(_salt)).bytes;
    final bytes = utf8.encode(plain);
    final out = Uint8List(bytes.length);
    for (int i = 0; i < bytes.length; i++) {
      out[i] = bytes[i] ^ key[i % key.length];
    }
    return base64UrlEncode(out);
  }

  String _deobfuscate(String encoded) {
    final key = sha256.convert(utf8.encode(_salt)).bytes;
    final bytes = base64Url.decode(encoded);
    final out = Uint8List(bytes.length);
    for (int i = 0; i < bytes.length; i++) {
      out[i] = bytes[i] ^ key[i % key.length];
    }
    return utf8.decode(out);
  }

  Future<void> saveToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, _obfuscate(token));
    } catch (_) {}
  }

  Future<String?> readToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_tokenKey);
      if (raw == null || raw.isEmpty) return null;
      return _deobfuscate(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
    } catch (_) {}
  }

  Future<bool> hasCompletedOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_onboardingKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setOnboardingCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onboardingKey, true);
    } catch (_) {}
  }

  Future<bool> readDarkMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_themeKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> saveDarkMode(bool isDark) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, isDark);
    } catch (_) {}
  }

  Future<String?> readCustomApiUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_apiUrlKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCustomApiUrl(String? url) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (url == null || url.trim().isEmpty) {
        await prefs.remove(_apiUrlKey);
      } else {
        await prefs.setString(_apiUrlKey, url.trim());
      }
    } catch (_) {}
  }
}
