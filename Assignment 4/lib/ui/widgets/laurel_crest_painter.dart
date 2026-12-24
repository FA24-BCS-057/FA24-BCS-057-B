import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/botanical_palette.dart';

/// Editorial University Seal & Botanical Laurel Crest CustomPainter
/// displayed on the Splash and Onboarding screens of SylvaAcad 057.
class LaurelCrestPainter extends CustomPainter {
  const LaurelCrestPainter({
    this.progress = 1.0,
    this.darkSurface = true,
  });

  final double progress;
  final bool darkSurface;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.44;
    final clamped = progress.clamp(0.0, 1.0);

    final goldColor = BotanicalPalette.champagneGold;
    final leafColor = darkSurface
        ? BotanicalPalette.sageEmerald
        : BotanicalPalette.pinePrimary;
    final ringColor = darkSurface
        ? Colors.white.withOpacity(0.18)
        : BotanicalPalette.sageBorder;

    // Outer subtle parchment/gold medallion ring
    final outerPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, radius * 1.06, outerPaint);

    // Animated golden seal arc
    final sealArcPaint = Paint()
      ..color = goldColor.withOpacity(0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.94),
      -math.pi / 2,
      math.pi * 2 * clamped,
      false,
      sealArcPaint,
    );

    // Botanical laurel branches (left & right arcs of paired leaves)
    const leafPairs = 7;
    final visiblePairs = (leafPairs * clamped).ceil().clamp(0, leafPairs);
    final leafPaint = Paint()
      ..color = leafColor
      ..style = PaintingStyle.fill;
    final accentLeafPaint = Paint()
      ..color = goldColor.withOpacity(0.85)
      ..style = PaintingStyle.fill;

    for (int side in [-1, 1]) {
      for (int i = 0; i < visiblePairs; i++) {
        final t = i / (leafPairs - 1);
        final angle = math.pi * 0.68 - t * math.pi * 0.88;
        final mappedAngle = side == 1 ? angle : (math.pi - angle);
        final leafPos = Offset(
          center.dx + math.cos(mappedAngle) * radius * 0.80,
          center.dy + math.sin(mappedAngle) * radius * 0.80,
        );

        canvas.save();
        canvas.translate(leafPos.dx, leafPos.dy);
        canvas.rotate(mappedAngle + (side * 0.55));
        final leafPath = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(radius * 0.11, -radius * 0.08, radius * 0.22, 0)
          ..quadraticBezierTo(radius * 0.11, radius * 0.08, 0, 0);
        canvas.drawPath(leafPath, i.isEven ? accentLeafPaint : leafPaint);
        canvas.restore();
      }
    }

    // Inner Academic Heraldic Shield
    final shieldWidth = radius * 0.72;
    final shieldHeight = radius * 0.84;
    final shieldTop = center.dy - shieldHeight * 0.48;
    final shieldPath = Path()
      ..moveTo(center.dx - shieldWidth * 0.5, shieldTop)
      ..lineTo(center.dx + shieldWidth * 0.5, shieldTop)
      ..lineTo(center.dx + shieldWidth * 0.5, shieldTop + shieldHeight * 0.46)
      ..quadraticBezierTo(
        center.dx + shieldWidth * 0.46,
        shieldTop + shieldHeight * 0.82,
        center.dx,
        shieldTop + shieldHeight,
      )
      ..quadraticBezierTo(
        center.dx - shieldWidth * 0.46,
        shieldTop + shieldHeight * 0.82,
        center.dx - shieldWidth * 0.5,
        shieldTop + shieldHeight * 0.46,
      )
      ..close();

    final shieldFill = Paint()
      ..color = darkSurface
          ? BotanicalPalette.pineDeep
          : BotanicalPalette.pinePrimary
      ..style = PaintingStyle.fill;
    final shieldStroke = Paint()
      ..color = goldColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawPath(shieldPath, shieldFill);
    canvas.drawPath(shieldPath, shieldStroke);

    // Open Academic Folio / Book motif inside shield
    final folioPaint = Paint()
      ..color = BotanicalPalette.parchmentBg
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bookW = shieldWidth * 0.44;
    final bookH = shieldHeight * 0.28;
    final bookCenterY = center.dy + 2;

    final leftPage = Path()
      ..moveTo(center.dx, bookCenterY - bookH * 0.45)
      ..quadraticBezierTo(
        center.dx - bookW * 0.5,
        bookCenterY - bookH * 0.65,
        center.dx - bookW,
        bookCenterY - bookH * 0.35,
      )
      ..lineTo(center.dx - bookW, bookCenterY + bookH * 0.45)
      ..quadraticBezierTo(
        center.dx - bookW * 0.5,
        bookCenterY + bookH * 0.25,
        center.dx,
        bookCenterY + bookH * 0.5,
      );

    final rightPage = Path()
      ..moveTo(center.dx, bookCenterY - bookH * 0.45)
      ..quadraticBezierTo(
        center.dx + bookW * 0.5,
        bookCenterY - bookH * 0.65,
        center.dx + bookW,
        bookCenterY - bookH * 0.35,
      )
      ..lineTo(center.dx + bookW, bookCenterY + bookH * 0.45)
      ..quadraticBezierTo(
        center.dx + bookW * 0.5,
        bookCenterY + bookH * 0.25,
        center.dx,
        bookCenterY + bookH * 0.5,
      );

    canvas.drawPath(leftPage, folioPaint);
    canvas.drawPath(rightPage, folioPaint);

    // Center spine & botanical star crest
    canvas.drawLine(
      Offset(center.dx, bookCenterY - bookH * 0.45),
      Offset(center.dx, bookCenterY + bookH * 0.5),
      folioPaint,
    );

    final dotPaint = Paint()..color = goldColor;
    canvas.drawCircle(
      Offset(center.dx, shieldTop + shieldHeight * 0.20),
      radius * 0.055,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant LaurelCrestPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.darkSurface != darkSurface;
  }
}
