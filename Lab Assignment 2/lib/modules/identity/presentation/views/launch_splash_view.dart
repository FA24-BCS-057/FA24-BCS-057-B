import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/kinetix_router_app.dart';
import '../../../../core/components/kinetix_constellation_painter.dart';
import '../../../../core/theme/kinetix_design_system.dart';
import '../state/identity_controller.dart';

/// Animated architectural splash screen for KinetixAuth 057.
///
/// Renders the geometric biometric prism emblem over a live constellation
/// canopy while restoring any persisted Supabase session and routing safely.
class LaunchSplashView extends ConsumerStatefulWidget {
  const LaunchSplashView({
    super.key,
    this.minimumDisplayDuration = const Duration(milliseconds: 1150),
  });

  final Duration minimumDisplayDuration;

  @override
  ConsumerState<LaunchSplashView> createState() => _LaunchSplashViewState();
}

class _LaunchSplashViewState extends ConsumerState<LaunchSplashView>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _constellationController;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _constellationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();

    _scaleAnim = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOutBack),
    );
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    _pulseController.forward();
    _bootstrapSession();
  }

  Future<void> _bootstrapSession() async {
    final results = await Future.wait<Object?>([
      ref.read(identityControllerProvider.notifier).bootstrap(),
      Future<void>.delayed(widget.minimumDisplayDuration),
    ]);

    if (!mounted) return;
    final status = results.first as IdentityStatus;
    final destination = switch (status) {
      IdentityStatus.authenticated => KinetixRoutes.home,
      IdentityStatus.onboarding => KinetixRoutes.welcome,
      IdentityStatus.awaitingVerification => KinetixRoutes.verifyEmail,
      IdentityStatus.initializing ||
      IdentityStatus.unauthenticated =>
        KinetixRoutes.signIn,
    };

    Navigator.of(context).pushReplacementNamed(destination);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _constellationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(identityControllerProvider);

    return Scaffold(
      backgroundColor: KinetixColors.midnightNavy,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _constellationController,
              builder: (context, _) {
                return CustomPaint(
                  painter: KinetixConstellationPainter(
                    phase: _constellationController.value,
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Center(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: ScaleTransition(
                  scale: _scaleAnim,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: KinetixColors.navyElevated.withOpacity(0.75),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: KinetixColors.glacierCyan.withOpacity(0.35),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    KinetixColors.cobaltElectric.withOpacity(0.28),
                                blurRadius: 32,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const KinetixPrismLogo(size: 74),
                        ),
                        const SizedBox(height: 26),
                        Text(
                          'KinetixAuth 057',
                          style: KinetixTypography.display(
                            30,
                            weight: FontWeight.w800,
                            color: KinetixColors.pureWhite,
                            letterSpacing: -0.9,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'ARCHITECTURAL IDENTITY SUITE',
                          style: KinetixTypography.mono(
                            11.5,
                            weight: FontWeight.w600,
                            color: KinetixColors.glacierCyan,
                            letterSpacing: 1.8,
                          ),
                        ),
                        const SizedBox(height: 44),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: KinetixColors.navyElevated.withOpacity(0.85),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: KinetixColors.navyLine,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    KinetixColors.glacierCyan,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                state.isCloudConfigured
                                    ? 'VERIFYING SESSION TELEMETRY'
                                    : 'INITIALIZING SECURITY ENGINE',
                                style: KinetixTypography.mono(
                                  10.5,
                                  weight: FontWeight.w600,
                                  color: KinetixColors.iceTint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: SafeArea(
              top: false,
              child: Center(
                child: Text(
                  'FA24-BCS-057  •  ZERO-TRUST PKCE',
                  style: KinetixTypography.mono(
                    10.5,
                    color: KinetixColors.iceTint.withOpacity(0.55),
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
