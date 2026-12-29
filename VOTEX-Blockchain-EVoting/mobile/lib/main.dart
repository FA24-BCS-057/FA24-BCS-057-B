import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase/supabase.dart';
import 'core/config/app_config.dart';
import 'core/theme/votex_theme.dart';
import 'features/auth/splash_screen.dart';

/// Optional direct Supabase client (public anon key only).
SupabaseClient? votexSupabaseClient;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (AppConfig.supabaseUrl.isNotEmpty && AppConfig.supabaseAnonKey.isNotEmpty) {
    votexSupabaseClient = SupabaseClient(
      AppConfig.supabaseUrl,
      AppConfig.supabaseAnonKey,
    );
  }

  runApp(const ProviderScope(child: VotexApp()));
}

class VotexApp extends StatelessWidget {
  const VotexApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VOTEX — The Future of Digital Democracy',
      debugShowCheckedModeBanner: false,
      theme: VotexTheme.dark(),
      darkTheme: VotexTheme.dark(),
      themeMode: ThemeMode.dark,
      home: const SplashScreen(),
    );
  }
}
