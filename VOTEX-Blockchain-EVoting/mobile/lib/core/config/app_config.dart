import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppConfig {
  static const String _envApiUrl = String.fromEnvironment('VOTEX_API_BASE_URL');
  static String? runtimeApiUrlOverride;
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String walletConnectProjectId =
      String.fromEnvironment('WALLETCONNECT_PROJECT_ID');

  static const int sepoliaChainId = 11155111;
  static const String sepoliaNetworkName = 'Ethereum Sepolia Testnet';
  static const String sepoliaExplorerUrl = 'https://sepolia.etherscan.io';
  static const String legacyEvotingProxy =
      '0x4B767a2856F695Cb1e797879236cfa306B5eC4F0';
  static const String legacyEvtToken =
      '0x80F11925940F0aEF883B03B17fD9A4220aBF4302';

  static const String defaultLiveApiUrl =
      'https://votex-evoting-api.onrender.com/api/v1';

  static String get apiBaseUrl {
    if (runtimeApiUrlOverride != null && runtimeApiUrlOverride!.trim().isNotEmpty) {
      return runtimeApiUrlOverride!.trim();
    }
    if (_envApiUrl.isNotEmpty) return _envApiUrl;
    return defaultLiveApiUrl;
  }

  static bool get isDesktopPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux);

  static bool isDesktopLayout(BuildContext context) =>
      MediaQuery.of(context).size.width >= 860;
}
