import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/navigation/votex_transitions.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/votex_theme.dart';
import '../../core/widgets/votex_widgets.dart';
import '../admin/admin_shell.dart';
import '../trustee/trustee_shell.dart';
import '../voter/voter_shell.dart';
import 'onboarding_screen.dart';
import 'welcome_and_auth_screens.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _orbitCtrl;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _scale = Tween<double>(begin: 0.80, end: 1.0).animate(
      CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutBack),
    );
    _opacity = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    bool onboarded = false;
    try {
      final storage = ref.read(secureStorageProvider);
      final savedUrl = await storage.readCustomApiUrl().timeout(
            const Duration(seconds: 2),
            onTimeout: () => null,
          );
      if (savedUrl != null && savedUrl.isNotEmpty) {
        AppConfig.runtimeApiUrlOverride = savedUrl;
      }
      await ref
          .read(authProvider.notifier)
          .restoreSession()
          .timeout(const Duration(seconds: 3), onTimeout: () {});
      onboarded = await storage.hasCompletedOnboarding().timeout(
            const Duration(seconds: 2),
            onTimeout: () => false,
          );
    } catch (_) {
      // Never stall on splash if local storage or network is unavailable
    }

    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    final auth = ref.read(authProvider);
    Widget destination;
    if (auth.isAuthenticated) {
      destination = routeForRole(auth.user!.role);
    } else if (!onboarded) {
      destination = const OnboardingScreen();
    } else {
      destination = const WelcomeScreen();
    }

    Navigator.of(context).pushReplacement(votexSlideFadeRoute(destination));
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _orbitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VotexColors.bgPrimary,
      body: Container(
        decoration: const BoxDecoration(gradient: VotexColors.heroGradient),
        child: Center(
          child: FadeTransition(
            opacity: _opacity,
            child: ScaleTransition(
              scale: _scale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 132,
                    height: 132,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _orbitCtrl,
                          builder: (_, __) => Transform.rotate(
                            angle: _orbitCtrl.value * 2 * math.pi,
                            child: Container(
                              width: 126,
                              height: 126,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: VotexColors.neonCyan.withOpacity(0.28),
                                  width: 1.5,
                                ),
                              ),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: Container(
                                  width: 9,
                                  height: 9,
                                  decoration: const BoxDecoration(
                                    color: VotexColors.neonCyan,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const Hero(
                          tag: 'votex-brand-crest',
                          child: VotexBrandMark(size: 84),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'VOTEX',
                    style: VotexTypography.display(
                      fontSize: 36,
                      letterSpacing: 4,
                      color: VotexColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'THE FUTURE OF DIGITAL DEMOCRACY',
                    style: VotexTypography.sans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2.2,
                      color: VotexColors.goldAccent,
                    ),
                  ),
                  const SizedBox(height: 36),
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: VotexColors.neonCyan,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget routeForRole(String role) {
  switch (role.toLowerCase()) {
    case 'admin':
      return const AdminShell();
    case 'trustee':
      return const TrusteeShell();
    default:
      return const VoterShell();
  }
}
