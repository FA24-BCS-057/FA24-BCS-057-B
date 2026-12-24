import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme/kinetix_design_system.dart';

/// CustomPainter rendering the KinetixAuth 057 architectural neo-bank backdrop:
/// Midnight Sapphire Navy gradient, precision dot-grid matrix, geometric
/// constellation nodes & vectors, and a glacier-cyan horizon glow.
class KinetixConstellationPainter extends CustomPainter {
  const KinetixConstellationPainter({
    this.phase = 0.0,
    this.showBottomCurve = false,
  });

  final double phase;
  final bool showBottomCurve;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Deep Midnight Navy base gradient
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF040D1A),
          KinetixColors.midnightNavy,
          Color(0xFF0D2242),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // 2. Subtle Glacier Cyan & Cobalt ambient glow orbs
    final cyanGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          KinetixColors.glacierCyan.withOpacity(0.18),
          KinetixColors.glacierCyan.withOpacity(0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.84, size.height * 0.18),
          radius: size.width * 0.52,
        ),
      );
    canvas.drawRect(rect, cyanGlow);

    final cobaltGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          KinetixColors.cobaltElectric.withOpacity(0.20),
          KinetixColors.cobaltElectric.withOpacity(0.0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.12, size.height * 0.72),
          radius: size.width * 0.48,
        ),
      );
    canvas.drawRect(rect, cobaltGlow);

    // 3. Precision architectural dot-grid matrix
    const spacing = 22.0;
    final dotPaint = Paint()
      ..color = KinetixColors.iceTint.withOpacity(0.07)
      ..style = PaintingStyle.fill;

    for (double x = 12; x < size.width; x += spacing) {
      for (double y = 12; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    // 4. Geometric constellation nodes & hairline vectors
    final drift = math.sin(phase * math.pi * 2) * 5.0;
    final nodes = <Offset>[
      Offset(size.width * 0.08, size.height * 0.24 + drift),
      Offset(size.width * 0.24, size.height * 0.14 - drift * 0.6),
      Offset(size.width * 0.42, size.height * 0.28 + drift * 0.4),
      Offset(size.width * 0.68, size.height * 0.15 - drift * 0.7),
      Offset(size.width * 0.88, size.height * 0.30 + drift * 0.5),
      Offset(size.width * 0.78, size.height * 0.58 - drift * 0.5),
      Offset(size.width * 0.20, size.height * 0.62 + drift * 0.4),
    ];

    final edges = <(int, int)>[
      (0, 1),
      (1, 2),
      (2, 3),
      (3, 4),
      (4, 5),
      (2, 5),
      (0, 6),
      (6, 2),
    ];

    final linePaint = Paint()
      ..color = KinetixColors.glacierCyan.withOpacity(0.14)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (final edge in edges) {
      canvas.drawLine(nodes[edge.$1], nodes[edge.$2], linePaint);
    }

    final nodeCorePaint = Paint()
      ..color = KinetixColors.glacierCyan.withOpacity(0.55)
      ..style = PaintingStyle.fill;
    final nodeHaloPaint = Paint()
      ..color = KinetixColors.glacierCyan.withOpacity(0.16)
      ..style = PaintingStyle.fill;

    for (final node in nodes) {
      canvas.drawCircle(node, 5.2, nodeHaloPaint);
      canvas.drawCircle(node, 2.0, nodeCorePaint);
    }

    // 5. Optional architectural curved arc accent along bottom edge
    if (showBottomCurve) {
      final curvePaint = Paint()
        ..color = KinetixColors.glacierCyan.withOpacity(0.24)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke;

      final curvePath = Path()
        ..moveTo(0, size.height - 22)
        ..quadraticBezierTo(
          size.width * 0.5,
          size.height + 10,
          size.width,
          size.height - 22,
        );
      canvas.drawPath(curvePath, curvePaint);
    }
  }

  @override
  bool shouldRepaint(covariant KinetixConstellationPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.showBottomCurve != showBottomCurve;
  }
}

/// Custom geometric biometric prism emblem for KinetixAuth 057.
class KinetixPrismLogo extends StatelessWidget {
  const KinetixPrismLogo({
    super.key,
    this.size = 56,
    this.glow = true,
  });

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PrismLogoPainter(glow: glow),
      ),
    );
  }
}

class _PrismLogoPainter extends CustomPainter {
  const _PrismLogoPainter({required this.glow});

  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.45;

    if (glow) {
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            KinetixColors.glacierCyan.withOpacity(0.35),
            KinetixColors.cobaltElectric.withOpacity(0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.25));
      canvas.drawCircle(center, radius * 1.25, glowPaint);
    }

    // Outer hexagonal shield
    final hex = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 3 * i) - math.pi / 2;
      final pt = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        hex.moveTo(pt.dx, pt.dy);
      } else {
        hex.lineTo(pt.dx, pt.dy);
      }
    }
    hex.close();

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF173B75),
          KinetixColors.midnightNavy,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(hex, fillPaint);

    final borderPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          KinetixColors.glacierCyan,
          KinetixColors.cobaltElectric,
        ],
      ).createShader(Offset.zero & size)
      ..strokeWidth = size.shortestSide * 0.042
      ..style = PaintingStyle.stroke;
    canvas.drawPath(hex, borderPaint);

    // Inner diamond prism facet
    final innerR = radius * 0.56;
    final top = Offset(center.dx, center.dy - innerR);
    final right = Offset(center.dx + innerR * 0.85, center.dy);
    final bottom = Offset(center.dx, center.dy + innerR);
    final left = Offset(center.dx - innerR * 0.85, center.dy);

    final leftFacet = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(center.dx, center.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(left.dx, left.dy)
      ..close();

    final rightFacet = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(center.dx, center.dy)
      ..close();

    canvas.drawPath(
      leftFacet,
      Paint()..color = KinetixColors.cobaltElectric.withOpacity(0.9),
    );
    canvas.drawPath(
      rightFacet,
      Paint()..color = KinetixColors.glacierCyan.withOpacity(0.88),
    );

    // Precision central keyline
    canvas.drawLine(
      top,
      bottom,
      Paint()
        ..color = KinetixColors.pureWhite.withOpacity(0.8)
        ..strokeWidth = math.max(1.0, size.shortestSide * 0.025),
    );
  }

  @override
  bool shouldRepaint(covariant _PrismLogoPainter oldDelegate) =>
      oldDelegate.glow != glow;
}

/// Architectural split-canvas screen layout:
/// Dark Midnight Navy curved top canopy + floating crisp white lower sheet.
class KinetixSplitCanopyScaffold extends StatelessWidget {
  const KinetixSplitCanopyScaffold({
    super.key,
    required this.header,
    required this.body,
    this.canopyTopPadding = 12,
    this.canopyBottomPadding = 28,
    this.sheetBackground = KinetixColors.pureWhite,
    this.showBackButton = false,
    this.onBack,
    this.trailingAction,
  });

  final Widget header;
  final Widget body;
  final double canopyTopPadding;
  final double canopyBottomPadding;
  final Color sheetBackground;
  final bool showBackButton;
  final VoidCallback? onBack;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showBackButton || trailingAction != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      children: [
                        if (showBackButton)
                          Material(
                            color: KinetixColors.navyElevated.withOpacity(0.85),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(
                                color: KinetixColors.navyLine,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: onBack ?? () => Navigator.of(context).pop(),
                              child: const SizedBox(
                                width: 40,
                                height: 40,
                                child: Icon(
                                  Icons.arrow_back_rounded,
                                  color: KinetixColors.pureWhite,
                                  size: 20,
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 40),
                        const Spacer(),
                        if (trailingAction != null) trailingAction!,
                      ],
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    canopyTopPadding,
                    24,
                    canopyBottomPadding,
                  ),
                  child: header,
                ),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: sheetBackground,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.24),
                          blurRadius: 28,
                          offset: const Offset(0, -8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                        child: body,
                      ),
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
