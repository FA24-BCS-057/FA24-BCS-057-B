import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/citadel_palette.dart';
import 'data/citadel_persistence.dart';
import 'screens/citadel_home_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const ProviderScope(child: PrismCitadelApp()));
}

class PrismCitadelApp extends ConsumerStatefulWidget {
  const PrismCitadelApp({super.key, this.homeOverride});

  final Widget? homeOverride;

  @override
  ConsumerState<PrismCitadelApp> createState() => _PrismCitadelAppState();
}

class _PrismCitadelAppState extends ConsumerState<PrismCitadelApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(citadelProfileProvider.notifier).hydrate();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PrismCitadel 3D 057',
      debugShowCheckedModeBanner: false,
      theme: CitadelPalette.buildTheme(),
      home: widget.homeOverride ?? const CitadelHomeView(),
    );
  }
}
