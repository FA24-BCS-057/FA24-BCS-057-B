// ignore_for_file: deprecated_member_use

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/chroma_vial_models_057.dart';

class CrystalBottleWidget057 extends StatelessWidget {
  final CrystalVial057 vial;
  final int index;
  final bool isPicked;
  final bool isHintDonor;
  final bool isHintReceiver;
  final bool isPourDonor;
  final bool isPourReceiver;
  final bool isRejected;
  final double tiltAngle;
  final double ripplePhase;
  final double drainingUnits;
  final PotionHue057? incomingHue;
  final double incomingUnits;
  final VoidCallback onTap;

  const CrystalBottleWidget057({
    super.key,
    required this.vial,
    required this.index,
    required this.isPicked,
    required this.isHintDonor,
    required this.isHintReceiver,
    required this.isPourDonor,
    required this.isPourReceiver,
    required this.isRejected,
    required this.tiltAngle,
    required this.ripplePhase,
    this.drainingUnits = 0.0,
    this.incomingHue,
    this.incomingUnits = 0.0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dy = (isPicked && !isPourDonor) ? -24.0 : 0.0;
    final zoom = (isPicked || isPourDonor) ? 1.06 : 1.0;
    final dx = isRejected ? math.sin(ripplePhase * math.pi * 8) * 6.0 : 0.0;

    return GestureDetector(
      onTap: onTap,
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform.rotate(
          angle: tiltAngle,
          alignment: Alignment.topCenter,
          child: Transform.scale(
            scale: zoom,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isHintDonor || isHintReceiver)
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isHintDonor
                          ? const Color(0xFFF4A261)
                          : const Color(0xFF34D399),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isHintDonor ? 'FROM' : 'TO',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0E2119),
                      ),
                    ),
                  )
                else if (vial.isCompleteMonochrome)
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF34D399), Color(0xFF10B981)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.spa_rounded,
                            size: 11, color: Color(0xFF0E2119)),
                        SizedBox(width: 2),
                        Text(
                          'PURE',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0E2119),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  const SizedBox(height: 18),
                SizedBox(
                  width: 64,
                  height: 146,
                  child: CustomPaint(
                    painter: CrystalBottlePainter057(
                      vial: vial,
                      isPicked: isPicked,
                      isHinted: isHintDonor || isHintReceiver,
                      isActivePour: isPourDonor || isPourReceiver,
                      ripplePhase: ripplePhase,
                      drainingUnits: drainingUnits,
                      incomingHue: incomingHue,
                      incomingUnits: incomingUnits,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: isPicked
                        ? const Color(0xFF34D399).withOpacity(0.24)
                        : Colors.black26,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'FLASK ${index + 1}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: isPicked
                          ? const Color(0xFF6EE7B7)
                          : const Color(0xFFA7F3D0).withOpacity(0.75),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CrystalBottlePainter057 extends CustomPainter {
  final CrystalVial057 vial;
  final bool isPicked;
  final bool isHinted;
  final bool isActivePour;
  final double ripplePhase;
  final double drainingUnits;
  final PotionHue057? incomingHue;
  final double incomingUnits;

  CrystalBottlePainter057({
    required this.vial,
    required this.isPicked,
    required this.isHinted,
    required this.isActivePour,
    required this.ripplePhase,
    this.drainingUnits = 0.0,
    this.incomingHue,
    this.incomingUnits = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bodyLeft = w * 0.11;
    final bodyRight = w * 0.89;
    final neckLeft = w * 0.25;
    final neckRight = w * 0.75;
    const neckTop = 11.0;
    const shoulderTop = 27.0;
    final bottom = h - 4.0;
    final bw = bodyRight - bodyLeft;
    final radius = bw / 2;

    // Sculpted narrow-neck apothecary flask contour
    final bottlePath = Path()
      ..moveTo(neckLeft, neckTop)
      ..lineTo(neckLeft, shoulderTop - 6)
      ..quadraticBezierTo(neckLeft, shoulderTop, bodyLeft, shoulderTop + 8)
      ..lineTo(bodyLeft, bottom - radius)
      ..arcToPoint(
        Offset(bodyRight, bottom - radius),
        radius: Radius.circular(radius),
        clockwise: false,
      )
      ..lineTo(bodyRight, shoulderTop + 8)
      ..quadraticBezierTo(neckRight, shoulderTop, neckRight, shoulderTop - 6)
      ..lineTo(neckRight, neckTop);

    const inset = 3.2;
    final inLeft = bodyLeft + inset;
    final inRight = bodyRight - inset;
    const inTop = shoulderTop + 6.0;
    final inBottom = bottom - inset;
    final inRadius = (inRight - inLeft) / 2;

    final clipPath = Path()
      ..moveTo(inLeft, inTop)
      ..lineTo(inLeft, inBottom - inRadius)
      ..arcToPoint(
        Offset(inRight, inBottom - inRadius),
        radius: Radius.circular(inRadius),
        clockwise: false,
      )
      ..lineTo(inRight, inTop)
      ..close();

    if (isPicked || isHinted || vial.isCompleteMonochrome) {
      final haloColor = vial.isCompleteMonochrome
          ? const Color(0xFF34D399)
          : isHinted
              ? const Color(0xFFF4A261)
              : const Color(0xFF6EE7B7);
      canvas.drawPath(
        bottlePath,
        Paint()
          ..color = haloColor.withOpacity(0.34)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13),
      );
    }

    canvas.drawPath(
      bottlePath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withOpacity(0.14),
            Colors.white.withOpacity(0.04),
            const Color(0xFF6EE7B7).withOpacity(0.12),
          ],
        ).createShader(Rect.fromLTWH(bodyLeft, neckTop, bw, h)),
    );

    // Draw clipped liquid segments with live continuous drain/fill
    canvas.save();
    canvas.clipPath(clipPath);

    final innerH = inBottom - inTop - 4.0;
    final unitH = innerH / vial.capacity;

    final stack = <MapEntry<PotionHue057, double>>[];
    for (final h in vial.segments) {
      stack.add(MapEntry(h, 1.0));
    }

    double remDrain = drainingUnits;
    for (int i = stack.length - 1; i >= 0 && remDrain > 0; i--) {
      final cur = stack[i].value;
      if (cur <= remDrain) {
        remDrain -= cur;
        stack[i] = MapEntry(stack[i].key, 0.0);
      } else {
        stack[i] = MapEntry(stack[i].key, cur - remDrain);
        remDrain = 0;
      }
    }
    stack.removeWhere((e) => e.value <= 0.001);

    if (incomingHue != null && incomingUnits > 0.001) {
      stack.add(MapEntry(incomingHue!, incomingUnits));
    }

    double curBot = inBottom;
    for (int i = 0; i < stack.length; i++) {
      final hue = stack[i].key;
      final units = stack[i].value;
      final segH = units * unitH;
      final segBottom = curBot;
      final segTop = segBottom - segH;
      curBot = segTop;
      final isTop = i == stack.length - 1;

      final rect = Rect.fromLTRB(inLeft - 2, segTop, inRight + 2, segBottom + 2);
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            hue.shadowColor,
            hue.baseColor,
            hue.shimmerColor,
            hue.baseColor,
          ],
          stops: const [0.0, 0.3, 0.72, 1.0],
        ).createShader(rect);

      if (isTop) {
        final wave = Path()
          ..moveTo(inLeft - 2, segBottom + 2)
          ..lineTo(inLeft - 2, segTop);
        const steps = 12;
        final dx = (inRight - inLeft + 4) / steps;
        for (int s = 0; s <= steps; s++) {
          final x = inLeft - 2 + s * dx;
          final amp = (isPicked || isActivePour) ? 3.0 : 1.4;
          final y = segTop +
              math.sin((s / steps) * math.pi * 2 + ripplePhase * math.pi * 2) *
                  amp;
          wave.lineTo(x, y);
        }
        wave.lineTo(inRight + 2, segBottom + 2);
        wave.close();
        canvas.drawPath(wave, paint);

        canvas.drawOval(
          Rect.fromCenter(
            center: Offset((inLeft + inRight) / 2, segTop + 1),
            width: inRight - inLeft - 3,
            height: 4.5,
          ),
          Paint()
            ..color = hue.shimmerColor.withOpacity(0.82)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      } else {
        canvas.drawRect(rect, paint);
      }

      // Effervescent bubbles
      final bubblePaint = Paint()..color = Colors.white.withOpacity(0.42);
      for (int b = 0; b < 2; b++) {
        final bx =
            inLeft + 7 + ((i * 13 + b * 15) % (inRight - inLeft - 14));
        final rise = ((ripplePhase + i * 0.22 + b * 0.45) % 1.0) *
            math.max(4.0, segH - 4);
        final by = segBottom - 3 - rise;
        canvas.drawCircle(Offset(bx, by), 1.5 + b * 0.6, bubblePaint);
      }
    }

    canvas.restore();

    // Specular pearl glass reflection strip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bodyLeft + 5, shoulderTop + 12, 3.5, h * 0.56),
        const Radius.circular(3),
      ),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withOpacity(0.62),
            Colors.white.withOpacity(0.15),
            Colors.transparent,
          ],
        ).createShader(
            Rect.fromLTWH(bodyLeft + 5, shoulderTop + 10, 4, h * 0.58)),
    );

    final rimColor = vial.isCompleteMonochrome
        ? const Color(0xFF34D399)
        : isPicked
            ? const Color(0xFF6EE7B7)
            : isHinted
                ? const Color(0xFFF4A261)
                : const Color(0xFFA7F3D0).withOpacity(0.72);

    final borderPaint = Paint()
      ..color = rimColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (isPicked || isHinted) ? 2.6 : 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(bottlePath, borderPaint);

    // Flared apothecary bottle collar lip
    final lip = RRect.fromRectAndRadius(
      Rect.fromLTWH(
          neckLeft - 3.5, neckTop - 4.5, (neckRight - neckLeft) + 7.0, 6.0),
      const Radius.circular(5),
    );
    canvas.drawRRect(lip, Paint()..color = Colors.white.withOpacity(0.24));
    canvas.drawRRect(lip, borderPaint);

    // Rose-Gold Blossom Stopper when bottle is completed
    if (vial.isCompleteMonochrome) {
      final stopperCenter = Offset(w / 2, neckTop - 5);
      canvas.drawCircle(
        stopperCenter,
        6.5,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFFFEF3C7), Color(0xFFF4A261), Color(0xFFE76F51)],
          ).createShader(Rect.fromCircle(center: stopperCenter, radius: 7)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CrystalBottlePainter057 oldDelegate) => true;
}

class LivePourStreamPainter057 extends CustomPainter {
  final Offset spoutPoint;
  final Offset targetPoint;
  final PotionHue057 hue;
  final double phase;

  LivePourStreamPainter057({
    required this.spoutPoint,
    required this.targetPoint,
    required this.hue,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(spoutPoint.dx, spoutPoint.dy);
    const steps = 16;
    for (int i = 1; i <= steps; i++) {
      final t = i / steps;
      final x = spoutPoint.dx +
          (targetPoint.dx - spoutPoint.dx) * t +
          math.cos(t * math.pi * 3 - phase * math.pi * 6) * 2.2;
      final y = spoutPoint.dy + (targetPoint.dy - spoutPoint.dy) * t;
      path.lineTo(x, y);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = hue.shimmerColor.withOpacity(0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = hue.baseColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = hue.shimmerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    final dropletPaint = Paint()..color = hue.shimmerColor;
    for (int d = 0; d < 5; d++) {
      final a = -math.pi + (d / 4.0) * math.pi;
      final dist = 5.0 + ((phase * 3 + d * 0.22) % 1.0) * 11.0;
      canvas.drawCircle(
        Offset(
          targetPoint.dx + math.cos(a) * dist,
          targetPoint.dy + math.sin(a) * dist * 0.6,
        ),
        2.3,
        dropletPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant LivePourStreamPainter057 oldDelegate) => true;
}

class StarburstCelebrationPainter057 extends CustomPainter {
  final double phase;

  StarburstCelebrationPainter057({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final palette = [
      const Color(0xFF34D399),
      const Color(0xFFF4A261),
      const Color(0xFFE76F51),
      const Color(0xFFFDE047),
      const Color(0xFF6EE7B7),
      const Color(0xFFF43F5E),
    ];
    final rng = math.Random(57);
    for (int i = 0; i < 44; i++) {
      final x0 = rng.nextDouble() * size.width;
      final spd = 0.45 + rng.nextDouble() * 0.85;
      final y = ((rng.nextDouble() + phase * spd) % 1.0) * size.height;
      final sway = math.cos(phase * math.pi * 2 + i) * 15;
      final p = Paint()..color = palette[i % palette.length].withOpacity(0.85);
      canvas.drawCircle(Offset(x0 + sway, y), (i % 3) + 2.8, p);
    }
  }

  @override
  bool shouldRepaint(covariant StarburstCelebrationPainter057 oldDelegate) =>
      oldDelegate.phase != phase;
}
