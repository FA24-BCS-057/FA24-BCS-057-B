import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/kinetix_router_app.dart';
import '../../../../core/components/kinetix_action_button.dart';
import '../../../../core/components/kinetix_constellation_painter.dart';
import '../../../../core/theme/kinetix_design_system.dart';
import '../state/identity_controller.dart';

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.stepCode,
    required this.title,
    required this.subtitle,
    required this.accentTag,
    required this.artVariant,
  });

  final String stepCode;
  final String title;
  final String subtitle;
  final String accentTag;
  final int artVariant;
}

/// Horizontal linear-progress 3-panel onboarding with bespoke geometric
/// biometric prism vector art and architectural split-canvas layout.
class WelcomeIntroView extends ConsumerStatefulWidget {
  const WelcomeIntroView({super.key});

  @override
  ConsumerState<WelcomeIntroView> createState() => _WelcomeIntroViewState();
}

class _WelcomeIntroViewState extends ConsumerState<WelcomeIntroView> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const List<_OnboardingSlideData> _slides = [
    _OnboardingSlideData(
      stepCode: '01 / VAULT ARCHITECTURE',
      title: 'Precision Neo-Bank\nIdentity Security',
      subtitle:
          'Built on Supabase Auth with PKCE flow, Row Level Security, and '
          'strict route guards protecting every authenticated workspace.',
      accentTag: 'AES-256 + PKCE',
      artVariant: 0,
    ),
    _OnboardingSlideData(
      stepCode: '02 / VERIFIED PROVISIONING',
      title: 'Cryptographic Email\nConfirmation Loop',
      subtitle:
          'Every registration enforces real-time password strength telemetry '
          'and verified inbox ownership before granting vault access.',
      accentTag: 'LIVE ARC STRENGTH',
      artVariant: 1,
    ),
    _OnboardingSlideData(
      stepCode: '03 / DIGITAL PASSPORT',
      title: 'Instant Identity\nPassport & Profile',
      subtitle:
          'Inspect your verified Supabase UUID, monitor session telemetry, '
          'and synchronize profile credentials in real time.',
      accentTag: 'CLOUD SYNCED',
      artVariant: 2,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _navigateTo(String route) async {
    await ref.read(identityControllerProvider.notifier).markOnboardingComplete();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(route);
  }

  void _nextPanel() {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _navigateTo(KinetixRoutes.register);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeSlide = _slides[_currentIndex];
    final isFinal = _currentIndex == _slides.length - 1;

    return Scaffold(
      backgroundColor: KinetixColors.midnightNavy,
      body: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: KinetixConstellationPainter(showBottomCurve: true),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Top brand row + linear segmented progress bar (NO circle dots!)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const KinetixPrismLogo(size: 32, glow: false),
                          const SizedBox(width: 10),
                          Text(
                            'KinetixAuth 057',
                            style: KinetixTypography.display(
                              16,
                              weight: FontWeight.w800,
                              color: KinetixColors.pureWhite,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => _navigateTo(KinetixRoutes.signIn),
                            style: TextButton.styleFrom(
                              foregroundColor: KinetixColors.iceTint,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                            ),
                            child: Text(
                              'Skip',
                              style: KinetixTypography.body(
                                13.5,
                                weight: FontWeight.w600,
                                color: KinetixColors.iceTint,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Horizontal linear progress bar (3 architectural tracks)
                      Row(
                        children: List.generate(_slides.length, (index) {
                          final isCompleted = index < _currentIndex;
                          final isActive = index == _currentIndex;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: index < _slides.length - 1 ? 8 : 0,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: Container(
                                  height: 4.5,
                                  color: KinetixColors.navyLine,
                                  child: AnimatedFractionallySizedBox(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeOutCubic,
                                    alignment: Alignment.centerLeft,
                                    widthFactor:
                                        isCompleted || isActive ? 1.0 : 0.0,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: isActive
                                              ? const [
                                                  KinetixColors.cobaltElectric,
                                                  KinetixColors.glacierCyan,
                                                ]
                                              : const [
                                                  KinetixColors.glacierCyan,
                                                  KinetixColors.glacierCyan,
                                                ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),

                // Geometric Biometric Prism Art Carousel in Navy Canopy
                Expanded(
                  flex: 5,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (index) {
                      setState(() => _currentIndex = index);
                    },
                    itemBuilder: (context, index) {
                      final slide = _slides[index];
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 196,
                                  height: 176,
                                  child: CustomPaint(
                                    painter: _BiometricPrismArtPainter(
                                      variant: slide.artVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: KinetixColors.navyElevated
                                        .withOpacity(0.9),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: KinetixColors.glacierCyan
                                          .withOpacity(0.4),
                                    ),
                                  ),
                                  child: Text(
                                    slide.accentTag,
                                    style: KinetixTypography.mono(
                                      10.5,
                                      weight: FontWeight.w700,
                                      color: KinetixColors.glacierCyan,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Floating crisp white architectural lower sheet
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: KinetixColors.pureWhite,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.22),
                        blurRadius: 24,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          activeSlide.stepCode,
                          style: KinetixTypography.mono(
                            11,
                            weight: FontWeight.w700,
                            color: KinetixColors.cobaltElectric,
                            letterSpacing: 0.9,
                          ),
                        ),
                        const SizedBox(height: 10),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Column(
                            key: ValueKey(_currentIndex),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeSlide.title,
                                style: KinetixTypography.display(
                                  26,
                                  weight: FontWeight.w800,
                                  color: KinetixColors.midnightNavy,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                activeSlide.subtitle,
                                style: KinetixTypography.body(
                                  14.5,
                                  color: KinetixColors.slateMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        KinetixActionButton(
                          label: isFinal ? 'Get Started' : 'Continue',
                          icon: isFinal
                              ? Icons.person_add_alt_1_rounded
                              : Icons.arrow_forward_rounded,
                          onPressed: _nextPanel,
                        ),
                        const SizedBox(height: 12),
                        KinetixActionButton(
                          label: 'Sign In to Existing Account',
                          variant: KinetixButtonVariant.outlined,
                          onPressed: () => _navigateTo(KinetixRoutes.signIn),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom vector art painter for the 3 onboarding panels.
class _BiometricPrismArtPainter extends CustomPainter {
  const _BiometricPrismArtPainter({required this.variant});

  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.shortestSide * 0.42;

    // Outer orbital ring
    final ringPaint = Paint()
      ..color = KinetixColors.glacierCyan.withOpacity(0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(center, baseR * 1.08, ringPaint);

    // Secondary dashed/segmented arc
    final arcPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          KinetixColors.cobaltElectric,
          KinetixColors.glacierCyan,
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: baseR * 0.88))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: baseR * 0.88),
      -math.pi * 0.75,
      math.pi * 1.45,
      false,
      arcPaint,
    );

    if (variant == 0) {
      // Biometric Prism Vault
      _drawPolygon(canvas, center, baseR * 0.64, 6, KinetixColors.navyElevated,
          KinetixColors.glacierCyan);
      _drawPolygon(canvas, center, baseR * 0.36, 4, KinetixColors.cobaltElectric,
          KinetixColors.pureWhite);
      canvas.drawCircle(
        center,
        6,
        Paint()..color = KinetixColors.glacierCyan,
      );
    } else if (variant == 1) {
      // Cryptographic Verification Envelope + Shield
      final cardRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: baseR * 1.24,
          height: baseR * 0.86,
        ),
        const Radius.circular(14),
      );
      canvas.drawRRect(
        cardRect,
        Paint()..color = KinetixColors.navyElevated,
      );
      canvas.drawRRect(
        cardRect,
        Paint()
          ..color = KinetixColors.glacierCyan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      final flap = Path()
        ..moveTo(cardRect.left + 10, cardRect.top + 12)
        ..lineTo(center.dx, center.dy + 6)
        ..lineTo(cardRect.right - 10, cardRect.top + 12);
      canvas.drawPath(
        flap,
        Paint()
          ..color = KinetixColors.cobaltElectric
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      // Verified badge dot
      final sealCenter = Offset(cardRect.right - 6, cardRect.top + 6);
      canvas.drawCircle(
        sealCenter,
        13,
        Paint()..color = KinetixColors.emeraldSuccess,
      );
      final check = Path()
        ..moveTo(sealCenter.dx - 5, sealCenter.dy)
        ..lineTo(sealCenter.dx - 1, sealCenter.dy + 4)
        ..lineTo(sealCenter.dx + 6, sealCenter.dy - 4);
      canvas.drawPath(
        check,
        Paint()
          ..color = KinetixColors.pureWhite
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    } else {
      // Digital Identity Passport Blueprint
      final passRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center,
          width: baseR * 1.32,
          height: baseR * 0.88,
        ),
        const Radius.circular(16),
      );
      canvas.drawRRect(
        passRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [KinetixColors.navySurface, KinetixColors.midnightNavy],
          ).createShader(passRect.outerRect),
      );
      canvas.drawRRect(
        passRect,
        Paint()
          ..color = KinetixColors.cobaltElectric
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      // Chip & Identity lines
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(passRect.left + 16, passRect.top + 16, 22, 16),
          const Radius.circular(4),
        ),
        Paint()..color = KinetixColors.glacierCyan.withOpacity(0.85),
      );
      final linePaint = Paint()
        ..color = KinetixColors.iceTint.withOpacity(0.75)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(passRect.left + 16, passRect.bottom - 24),
        Offset(passRect.right - 22, passRect.bottom - 24),
        linePaint,
      );
      canvas.drawLine(
        Offset(passRect.left + 16, passRect.bottom - 14),
        Offset(passRect.left + 64, passRect.bottom - 14),
        linePaint..color = KinetixColors.glacierCyan.withOpacity(0.55),
      );
    }
  }

  void _drawPolygon(
    Canvas canvas,
    Offset center,
    double radius,
    int sides,
    Color fill,
    Color stroke,
  ) {
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final angle = (2 * math.pi / sides) * i - math.pi / 2;
      final pt = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _BiometricPrismArtPainter oldDelegate) =>
      oldDelegate.variant != variant;
}
