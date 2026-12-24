import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/academic_constants.dart';
import 'core/theme/sylva_theme.dart';
import 'state/registry_providers.dart';
import 'ui/screens/academic_splash_view.dart';
import 'ui/screens/registrar_onboarding_view.dart';
import 'ui/screens/sylva_shell_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: SylvaAcadApp(),
    ),
  );
}

class SylvaAcadApp extends ConsumerStatefulWidget {
  const SylvaAcadApp({
    super.key,
    this.skipSplash = false,
  });

  final bool skipSplash;

  @override
  ConsumerState<SylvaAcadApp> createState() => _SylvaAcadAppState();
}

class _SylvaAcadAppState extends ConsumerState<SylvaAcadApp> {
  late bool _splashComplete;

  @override
  void initState() {
    super.initState();
    _splashComplete = widget.skipSplash;
    if (widget.skipSplash) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(registryControllerProvider.notifier).bootstrap();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(registryControllerProvider);

    Widget home;
    if (!_splashComplete) {
      home = AcademicSplashView(
        onBootComplete: () {
          if (mounted) {
            setState(() => _splashComplete = true);
          }
        },
      );
    } else if (!state.hasCompletedOnboarding) {
      home = const RegistrarOnboardingView();
    } else {
      home = const SylvaShellView();
    }

    return MaterialApp(
      title: AcademicConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: SylvaTheme.build(),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        child: home,
      ),
    );
  }
}
