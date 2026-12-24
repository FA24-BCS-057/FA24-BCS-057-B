import 'package:shared_preferences/shared_preferences.dart';

/// Indicates where the active Supabase connection settings were resolved from.
enum CloudAuthSource {
  dartDefine,
  localOverride,
  unconfigured,
}

/// Runtime-resolved Supabase configuration for KinetixAuth 057.
///
/// Credentials are NEVER hardcoded in source code. They are resolved either from
/// compile-time `--dart-define` / `--dart-define-from-file` values or from an
/// optional user-configured local override persisted in [SharedPreferences].
class CloudAuthEnv {
  const CloudAuthEnv({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.source,
  });

  static const String _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _envAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const String _prefUrlKey = 'kinetix_057_supabase_url';
  static const String _prefAnonKey = 'kinetix_057_supabase_anon_key';

  /// Deep-link redirect URI registered in AndroidManifest.xml and Supabase Auth.
  static const String redirectUrl =
      'pk.edu.comsats.fa24bcs057.kinetixauth://auth-callback';

  final String supabaseUrl;
  final String supabaseAnonKey;
  final CloudAuthSource source;

  bool get isConfigured =>
      isValidSupabaseUrl(supabaseUrl) &&
      isValidPublicAnonKey(supabaseAnonKey) &&
      source != CloudAuthSource.unconfigured;

  String get hostLabel {
    final uri = Uri.tryParse(supabaseUrl);
    if (uri == null || uri.host.isEmpty) {
      return 'Not connected';
    }
    return uri.host;
  }

  String get sourceLabel {
    switch (source) {
      case CloudAuthSource.dartDefine:
        return 'Environment (--dart-define)';
      case CloudAuthSource.localOverride:
        return 'Local Runtime Override';
      case CloudAuthSource.unconfigured:
        return 'Not Configured';
    }
  }

  /// Validates that [rawUrl] is an HTTPS URL with a valid host and not a placeholder.
  static bool isValidSupabaseUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.contains('your-project-ref')) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    return (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty &&
        uri.host.contains('.');
  }

  /// Validates that [rawKey] is a non-placeholder public anon/publishable key.
  static bool isValidPublicAnonKey(String rawKey) {
    final trimmed = rawKey.trim();
    if (trimmed.length < 20) return false;
    if (trimmed.contains('your-public-anon-key')) return false;
    if (trimmed.toLowerCase().contains('service_role')) return false;
    return true;
  }

  /// Resolves active configuration: local override takes precedence when saved,
  /// otherwise falls back to compile-time `--dart-define` values.
  static Future<CloudAuthEnv> resolve() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = (prefs.getString(_prefUrlKey) ?? '').trim();
    final savedKey = (prefs.getString(_prefAnonKey) ?? '').trim();

    if (isValidSupabaseUrl(savedUrl) && isValidPublicAnonKey(savedKey)) {
      return CloudAuthEnv(
        supabaseUrl: savedUrl,
        supabaseAnonKey: savedKey,
        source: CloudAuthSource.localOverride,
      );
    }

    final defineUrl = _envUrl.trim();
    final defineKey = _envAnonKey.trim();
    if (isValidSupabaseUrl(defineUrl) && isValidPublicAnonKey(defineKey)) {
      return CloudAuthEnv(
        supabaseUrl: defineUrl,
        supabaseAnonKey: defineKey,
        source: CloudAuthSource.dartDefine,
      );
    }

    return const CloudAuthEnv(
      supabaseUrl: '',
      supabaseAnonKey: '',
      source: CloudAuthSource.unconfigured,
    );
  }

  /// Persists a local runtime Supabase URL and public anon key on this device.
  static Future<CloudAuthEnv> saveLocalOverride({
    required String url,
    required String anonKey,
  }) async {
    final cleanUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    final cleanKey = anonKey.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefUrlKey, cleanUrl);
    await prefs.setString(_prefAnonKey, cleanKey);
    return CloudAuthEnv(
      supabaseUrl: cleanUrl,
      supabaseAnonKey: cleanKey,
      source: CloudAuthSource.localOverride,
    );
  }

  /// Clears any saved local override and re-resolves from `--dart-define`.
  static Future<CloudAuthEnv> clearLocalOverride() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefUrlKey);
    await prefs.remove(_prefAnonKey);
    return resolve();
  }
}
