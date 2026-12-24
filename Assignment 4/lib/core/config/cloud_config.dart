import 'package:shared_preferences/shared_preferences.dart';

/// Holds the active Supabase cloud connection settings.
/// Reads compile-time --dart-define values first and supports runtime
/// overrides configured in the Settings dialog (persisted in SharedPreferences).
class CloudConnectionConfig {
  const CloudConnectionConfig({
    required this.url,
    required this.anonKey,
    required this.source,
  });

  static const String _prefUrlKey = 'sylva_supabase_url';
  static const String _prefAnonKey = 'sylva_supabase_anon_key';

  static const String envUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String envAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  final String url;
  final String anonKey;
  final String source; // 'preferences', 'dart-define', or 'unconfigured'

  bool get isConfigured {
    final cleanUrl = url.trim();
    final cleanKey = anonKey.trim();
    if (cleanUrl.isEmpty || cleanKey.isEmpty) return false;
    final uri = Uri.tryParse(cleanUrl);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) return false;
    if (cleanUrl.contains('YOUR-PROJECT-REF') ||
        cleanKey.contains('YOUR_SUPABASE')) {
      return false;
    }
    return uri.scheme == 'https' || uri.scheme == 'http';
  }

  String get hostLabel {
    if (!isConfigured) return 'Not configured';
    final uri = Uri.tryParse(url.trim());
    return uri?.host ?? url.trim();
  }

  String get maskedAnonKey {
    final key = anonKey.trim();
    if (key.isEmpty) return 'Not set';
    if (key.length <= 12) return '••••••••';
    return '${key.substring(0, 6)}••••••${key.substring(key.length - 4)}';
  }

  static Future<CloudConnectionConfig> load(SharedPreferences prefs) async {
    final savedUrl = (prefs.getString(_prefUrlKey) ?? '').trim();
    final savedKey = (prefs.getString(_prefAnonKey) ?? '').trim();
    if (savedUrl.isNotEmpty && savedKey.isNotEmpty) {
      return CloudConnectionConfig(
        url: savedUrl,
        anonKey: savedKey,
        source: 'preferences',
      );
    }

    final compileUrl = envUrl.trim();
    final compileKey = envAnonKey.trim();
    if (compileUrl.isNotEmpty && compileKey.isNotEmpty) {
      return CloudConnectionConfig(
        url: compileUrl,
        anonKey: compileKey,
        source: 'dart-define',
      );
    }

    return const CloudConnectionConfig(
      url: '',
      anonKey: '',
      source: 'unconfigured',
    );
  }

  static Future<CloudConnectionConfig> saveOverride(
    SharedPreferences prefs, {
    required String url,
    required String anonKey,
  }) async {
    final cleanUrl = url.trim();
    final cleanKey = anonKey.trim();
    await prefs.setString(_prefUrlKey, cleanUrl);
    await prefs.setString(_prefAnonKey, cleanKey);
    return CloudConnectionConfig(
      url: cleanUrl,
      anonKey: cleanKey,
      source: 'preferences',
    );
  }

  static Future<CloudConnectionConfig> clearOverride(
    SharedPreferences prefs,
  ) async {
    await prefs.remove(_prefUrlKey);
    await prefs.remove(_prefAnonKey);
    return load(prefs);
  }
}
