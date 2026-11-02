import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'constants/atelier_palette.dart';
import 'providers/atelier_controllers.dart';
import 'repositories/manuscript_repository.dart';
import 'screens/atelier_reader_view.dart';
import 'screens/atelier_shell_screen.dart';
import 'screens/emerald_scanner_screen.dart';
import 'screens/pagesnap_converter_screen.dart';
import 'services/atelier_db_engine.dart';
import 'theme/atelier_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = ManuscriptRepository057(AtelierDbEngine057.shared);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AtelierCatalogController(repo)..initializeWorkspace(),
        ),
        ChangeNotifierProvider(
          create: (_) => AtelierPrefsController(repo)..loadFromVault(),
        ),
      ],
      child: const PdfReader057App(),
    ),
  );
}

class PdfReader057App extends StatefulWidget {
  const PdfReader057App({super.key});

  @override
  State<PdfReader057App> createState() => _PdfReader057AppState();
}

class _PdfReader057AppState extends State<PdfReader057App> {
  bool _appliedDeepShot = false;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<AtelierCatalogController>();
    final prefs = context.watch<AtelierPrefsController>().prefs;
    final shot = Uri.base.queryParameters['shot'];

    if (!catalog.isBusy && !_appliedDeepShot && shot != null && shot.isNotEmpty) {
      _appliedDeepShot = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (shot == 'files') {
          catalog.switchTab(1);
        } else if (shot == 'files_shelf') {
          catalog.switchTab(1);
          if (!catalog.shelfGridMode) catalog.toggleShelfView();
        } else if (shot == 'collections') {
          catalog.switchTab(2);
        } else if (shot == 'profile') {
          catalog.switchTab(3);
        }
      });
    }

    Widget rootScreen = const AtelierShellScreen057();
    if (!catalog.isBusy && shot != null && catalog.manuscripts.isNotEmpty) {
      final targetMs = catalog.manuscripts.firstWhere(
        (m) => m.uid == 'ms_057_ux',
        orElse: () => catalog.manuscripts.first,
      );
      final compactMs = catalog.manuscripts.firstWhere(
        (m) => m.uid == 'ms_057_strategy',
        orElse: () => catalog.manuscripts.last,
      );
      if (shot == 'reader') {
        rootScreen = AtelierReaderView057(
          manuscript: targetMs,
          overrideStartSheet: 1,
        );
      } else if (shot == 'reader_markup') {
        rootScreen = AtelierReaderView057(
          manuscript: targetMs,
          overrideStartSheet: 1,
          startWithMarkupOpen: true,
        );
      } else if (shot == 'reader_search') {
        rootScreen = AtelierReaderView057(
          manuscript: targetMs,
          overrideStartSheet: 1,
          initialSearchTerm: 'Editorial',
        );
      } else if (shot == 'scanner') {
        rootScreen = const EmeraldScannerScreen057();
      } else if (shot == 'pagesnap') {
        rootScreen = PageSnapConverterScreen057(
          preselected: compactMs,
        );
      }
    }

    return MaterialApp(
      title: AtelierPalette057.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AtelierTheme057.lightEditorialTheme,
      darkTheme: AtelierTheme057.eveningDarkTheme,
      themeMode: prefs.useEveningTheme ? ThemeMode.dark : ThemeMode.light,
      home: rootScreen,
    );
  }
}
