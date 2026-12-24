import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/citadel_palette.dart';
import '../data/citadel_models.dart';
import '../engine/citadel_physics_controller.dart';

/// Renders the Light Luxury Architectural Gemstone 3D Tabletop Arena:
/// - Warm Ivory Marble surface with architectural grid & gilded cornice frame
/// - 3D sculpted ceramic/gemstone tiles with ambient occlusion, 7px bevel base,
///   directional top-left sunlight sheen, inner chamfered facet & fracture lines
/// - Dotted metallic brass wall-ricochet sightline
/// - 3D Pearl / Rose-Gold metallic spheres with specular highlights & prism trails
/// - Faceted gemstone shards, radial gold rings, prism beams & score callouts
class CitadelBoardPainter extends CustomPainter {
  CitadelBoardPainter({
    required this.controller,
  }) : super(repaint: controller);

  final CitadelPhysicsController controller;

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / CitadelPhysicsController.boardWidth;
    final scaleY = size.height / CitadelPhysicsController.boardHeight;
    final scale = math.min(scaleX, scaleY);

    final boardPixelWidth = CitadelPhysicsController.boardWidth * scale;
    final boardPixelHeight = CitadelPhysicsController.boardHeight * scale;
    final offsetX = (size.width - boardPixelWidth) / 2;
    final offsetY = (size.height - boardPixelHeight) / 2;

    canvas.save();
    canvas.translate(offsetX, offsetY);
    canvas.scale(scale, scale);

    _drawMarbleArena(canvas);
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(
      0,
      CitadelPhysicsController.topMargin,
      CitadelPhysicsController.boardWidth,
      CitadelPhysicsController.boardHeight - CitadelPhysicsController.topMargin,
    ));
    _drawPrismBeams(canvas);
    _drawBricksAndPickups(canvas);
    canvas.restore();
    _drawAimSightline(canvas);
    _drawLauncherPedestal(canvas);
    _drawSpheres(canvas);
    _drawParticles(canvas);
    _drawCallouts(canvas);

    canvas.restore();
  }

  void _drawMarbleArena(Canvas canvas) {
    const w = CitadelPhysicsController.boardWidth;
    const h = CitadelPhysicsController.boardHeight;
    const outerRect = Rect.fromLTWH(0, 0, w, h);
    final outerRRect =
        RRect.fromRectAndRadius(outerRect, const Radius.circular(26));

    // Subtle tabletop ambient shadow
    canvas.drawRRect(
      outerRRect.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color(0x221D2929)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );

    // Crisp Ivory Marble background gradient
    final surfacePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFFFEFB),
          Color(0xFFFBF8F1),
          Color(0xFFF5EFE4),
        ],
      ).createShader(outerRect);
    canvas.drawRRect(outerRRect, surfacePaint);

    // Clip inner architectural elements
    canvas.save();
    canvas.clipRRect(outerRRect);

    // Subtle diagonal marble veining
    final veinPaint = Paint()
      ..color = const Color(0x09C89632)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    for (int i = -2; i < 6; i++) {
      final path = Path()
        ..moveTo(i * 180.0, 0)
        ..quadraticBezierTo(i * 180.0 + 130, h * 0.45, i * 180.0 + 60, h);
      canvas.drawPath(path, veinPaint);
    }

    // Recessed architectural top cornice header strip
    const topBarRect =
        Rect.fromLTWH(0, 0, w, CitadelPhysicsController.topMargin);
    canvas.drawRect(
      topBarRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEEE7D8), Color(0xFFF8F4EC)],
        ).createShader(topBarRect),
    );
    canvas.drawLine(
      const Offset(0, CitadelPhysicsController.topMargin),
      const Offset(w, CitadelPhysicsController.topMargin),
      Paint()
        ..color = const Color(0xFFDACCB5)
        ..strokeWidth = 2.0,
    );

    // Faint architectural column guides on the marble board
    final gridPaint = Paint()
      ..color = const Color(0x141D2929)
      ..strokeWidth = 1.0;
    for (int c = 1; c < CitadelPhysicsController.cols; c++) {
      final x = CitadelPhysicsController.boardPadX +
          c * CitadelPhysicsController.cellWidth;
      canvas.drawLine(
        Offset(x, CitadelPhysicsController.topMargin + 8),
        Offset(x, CitadelPhysicsController.launchY - 40),
        gridPaint,
      );
    }

    // Danger threshold line at row 9 (subtle coral-brass dotted divider)
    const dangerY = CitadelPhysicsController.topMargin +
        CitadelPhysicsController.dangerRow *
            CitadelPhysicsController.cellHeight +
        4;
    final dangerPaint = Paint()
      ..color = CitadelPalette.coralRuby.withOpacity(0.45)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (double x = 22; x < w - 22; x += 20) {
      canvas.drawLine(Offset(x, dangerY), Offset(x + 9, dangerY), dangerPaint);
    }

    // Subtle danger threshold text label
    final dangerText = TextPainter(
      text: const TextSpan(
        text: 'CITADEL THRESHOLD',
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.2,
          color: Color(0x88E05263),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    dangerText.paint(
      canvas,
      Offset((w - dangerText.width) / 2, dangerY + 6),
    );

    // Top cornice engraving label
    final headerLabel = controller.isEndless
        ? 'ENDLESS CITADEL  •  WAVE ${controller.wave}'
        : 'CHAPTER ${controller.currentStageNumber}  •  ${(controller.currentStage?.title ?? 'CITADEL').toUpperCase()}';
    final topLabel = TextPainter(
      text: TextSpan(
        text: headerLabel,
        style: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 2.0,
          color: CitadelPalette.royalTeal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    topLabel.paint(
      canvas,
      Offset(
        (w - topLabel.width) / 2,
        (CitadelPhysicsController.topMargin - topLabel.height) / 2,
      ),
    );

    // Active Solar 2x golden ambient aura around perimeter
    if (controller.solarStrikeActive) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          outerRect.deflate(5),
          const Radius.circular(22),
        ),
        Paint()
          ..color = CitadelPalette.topazGold.withOpacity(0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
    }

    canvas.restore();

    // Crisp outer sculpted gilded brass frame border
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..color = CitadelPalette.travertineBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(outerRect.deflate(2.5), const Radius.circular(24)),
      Paint()
        ..color = CitadelPalette.brassLight.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _drawBricksAndPickups(Canvas canvas) {
    for (final brick in controller.bricks) {
      final rect = controller.brickRect(brick);
      if (brick.isPickup) {
        _drawJadePickupOrb(canvas, rect.center);
      } else {
        _drawSculptedGemBrick(canvas, brick, rect);
      }
    }
  }

  void _drawSculptedGemBrick(Canvas canvas, CitadelBrick brick, Rect rect) {
    const double bevelDepth = 7.0;
    const double cornerRadius = 13.0;

    final palette = switch (brick.kind) {
      BrickKind.prismRow => (
          light: const Color(0xFF4EC5A0),
          face: CitadelPalette.botanicalJade,
          bevel: CitadelPalette.jadeDark,
        ),
      BrickKind.prismColumn => (
          light: const Color(0xFFA788E6),
          face: CitadelPalette.royalAmethyst,
          bevel: CitadelPalette.amethystDark,
        ),
      BrickKind.rubyDetonator => (
          light: const Color(0xFFF37D8B),
          face: CitadelPalette.coralRuby,
          bevel: CitadelPalette.rubyDark,
        ),
      BrickKind.armoredPillar => (
          light: const Color(0xFFF5CA72),
          face: CitadelPalette.topazGold,
          bevel: CitadelPalette.topazDark,
        ),
      _ => CitadelPalette.gemColorsForHp(brick.hp),
    };

    // 1. Soft ambient occlusion drop shadow on the marble board
    final shadowRect = rect.shift(const Offset(3.5, bevelDepth + 4.5));
    canvas.drawRRect(
      RRect.fromRectAndRadius(shadowRect, const Radius.circular(cornerRadius)),
      Paint()
        ..color = const Color(0x2A1D2929)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5),
    );

    // 2. 3D Extruded ceramic/stone bevel base
    final baseRect = rect.shift(const Offset(0, bevelDepth));
    final baseRRect =
        RRect.fromRectAndRadius(baseRect, const Radius.circular(cornerRadius));
    canvas.drawRRect(
      baseRRect,
      Paint()..color = palette.bevel,
    );

    // 3. Elevated sculpted gemstone top face with directional sunlight gradient
    final faceRRect =
        RRect.fromRectAndRadius(rect, const Radius.circular(cornerRadius));
    final facePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          palette.light,
          palette.face,
          Color.lerp(palette.face, palette.bevel, 0.38)!,
        ],
      ).createShader(rect);
    canvas.drawRRect(faceRRect, facePaint);

    // 4. Inner chamfered architectural facet frame
    final innerFacet = rect.deflate(6.5);
    final innerRRect =
        RRect.fromRectAndRadius(innerFacet, const Radius.circular(8.0));
    canvas.drawRRect(
      innerRRect,
      Paint()
        ..color = Colors.white.withOpacity(0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // 5. Directional top-left sunlight gloss sheen
    canvas.save();
    canvas.clipRRect(faceRRect);
    final sheenPath = Path()
      ..moveTo(rect.left, rect.top)
      ..lineTo(rect.right * 0.7 + rect.left * 0.3, rect.top)
      ..lineTo(rect.left + rect.width * 0.28, rect.bottom * 0.55 + rect.top * 0.45)
      ..lineTo(rect.left, rect.top + rect.height * 0.65)
      ..close();
    canvas.drawPath(
      sheenPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.36),
            Colors.white.withOpacity(0.03),
          ],
        ).createShader(rect),
    );

    // 6. Armored Pillar gold filigree border
    if (brick.kind == BrickKind.armoredPillar) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(2.2), const Radius.circular(11)),
        Paint()
          ..color = const Color(0xFFFFF3C7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }

    // 7. Etched crack lines when damaged (hp < 65% of maxHp)
    if (brick.maxHp >= 2 && brick.hp < (brick.maxHp * 0.65)) {
      final severity = 1.0 - (brick.hp / brick.maxHp);
      final crackPaint = Paint()
        ..color = Colors.white.withOpacity(0.55)
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final crack1 = Path()
        ..moveTo(rect.left + 12, rect.top + 8)
        ..lineTo(rect.left + 26, rect.top + 22)
        ..lineTo(rect.left + 20, rect.top + 36);
      canvas.drawPath(crack1, crackPaint);

      if (severity > 0.52) {
        final crack2 = Path()
          ..moveTo(rect.right - 12, rect.bottom - 10)
          ..lineTo(rect.right - 25, rect.bottom - 24)
          ..lineTo(rect.right - 18, rect.bottom - 38);
        canvas.drawPath(crack2, crackPaint);
      }
    }

    // 8. Hit impact flash highlight
    if (brick.hitFlash > 0.01) {
      canvas.drawRRect(
        faceRRect,
        Paint()..color = Colors.white.withOpacity(brick.hitFlash * 0.58),
      );
    }
    canvas.restore();

    // 9. Crisp top edge rim highlight
    canvas.drawLine(
      Offset(rect.left + cornerRadius, rect.top + 1.5),
      Offset(rect.right - cornerRadius, rect.top + 1.5),
      Paint()
        ..color = Colors.white.withOpacity(0.55)
        ..strokeWidth = 1.5,
    );

    // 10. Special jewel emblem (Row Beam, Col Beam, Ruby Starburst)
    if (brick.isSpecialPower) {
      _drawSpecialEmblem(canvas, brick.kind, rect);
    }

    // 11. Bold engraved HP number
    final hpStyle = TextStyle(
      fontFamily: 'Roboto',
      fontSize: brick.isSpecialPower ? 18.5 : 22.0,
      fontWeight: FontWeight.w900,
      color: Colors.white,
      shadows: const [
        Shadow(
          color: Color(0x661D2929),
          offset: Offset(0, 1.5),
          blurRadius: 3,
        ),
      ],
    );
    final hpPainter = TextPainter(
      text: TextSpan(text: '${brick.hp}', style: hpStyle),
      textDirection: TextDirection.ltr,
    )..layout();

    final textY = brick.isSpecialPower
        ? rect.bottom - hpPainter.height - 6.5
        : rect.center.dy - hpPainter.height / 2;
    hpPainter.paint(
      canvas,
      Offset(rect.center.dx - hpPainter.width / 2, textY),
    );
  }

  void _drawSpecialEmblem(Canvas canvas, BrickKind kind, Rect rect) {
    final cx = rect.center.dx;
    final cy = rect.top + 19.5;
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.95)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    if (kind == BrickKind.prismRow) {
      // Double-headed horizontal prism arrow
      canvas.drawLine(Offset(cx - 18, cy), Offset(cx + 18, cy), paint);
      canvas.drawLine(Offset(cx - 18, cy), Offset(cx - 12, cy - 5), paint);
      canvas.drawLine(Offset(cx - 18, cy), Offset(cx - 12, cy + 5), paint);
      canvas.drawLine(Offset(cx + 18, cy), Offset(cx + 12, cy - 5), paint);
      canvas.drawLine(Offset(cx + 18, cy), Offset(cx + 12, cy + 5), paint);
    } else if (kind == BrickKind.prismColumn) {
      // Double-headed vertical prism arrow
      canvas.drawLine(Offset(cx, cy - 11), Offset(cx, cy + 11), paint);
      canvas.drawLine(Offset(cx, cy - 11), Offset(cx - 5, cy - 5), paint);
      canvas.drawLine(Offset(cx, cy - 11), Offset(cx + 5, cy - 5), paint);
      canvas.drawLine(Offset(cx, cy + 11), Offset(cx - 5, cy + 5), paint);
      canvas.drawLine(Offset(cx, cy + 11), Offset(cx + 5, cy + 5), paint);
    } else if (kind == BrickKind.rubyDetonator) {
      // 8-point starburst ruby detonator emblem
      final fillPaint = Paint()..color = const Color(0xFFFFF4D6);
      canvas.drawCircle(Offset(cx, cy), 4.5, fillPaint);
      for (int i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        canvas.drawLine(
          Offset(cx + math.cos(a) * 6.5, cy + math.sin(a) * 6.5),
          Offset(cx + math.cos(a) * 11.5, cy + math.sin(a) * 11.5),
          paint,
        );
      }
    }
  }

  void _drawJadePickupOrb(Canvas canvas, Offset center) {
    final pulse = 1.0 + math.sin(controller.visualClock * 5.0) * 0.08;

    // Outer luminous botanical jade halo ring
    canvas.drawCircle(
      center,
      23.5 * pulse,
      Paint()
        ..color = CitadelPalette.botanicalJade.withOpacity(0.18)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      20.5 * pulse,
      Paint()
        ..color = CitadelPalette.botanicalJade.withOpacity(0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Drop shadow
    canvas.drawCircle(
      center.translate(2, 5),
      15.5,
      Paint()
        ..color = const Color(0x281A5E48)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // 3D Jade Sphere body
    canvas.drawCircle(
      center,
      15.5,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.35),
          colors: [
            Color(0xFF9DF0D2),
            CitadelPalette.botanicalJade,
            CitadelPalette.jadeDark,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: 15.5)),
    );

    // Specular glint
    canvas.drawCircle(
      center.translate(-5, -5.5),
      4.0,
      Paint()..color = Colors.white.withOpacity(0.75),
    );

    // '+1' text badge
    final tp = TextPainter(
      text: const TextSpan(
        text: '+1',
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 13.5,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  void _drawAimSightline(Canvas canvas) {
    if (controller.phase != ArenaPhase.aiming) return;
    if (!controller.isDraggingAim) return;

    final points = controller.computeAimSightline();
    if (points.length < 2) return;

    // Subtle brass protractor arc around launcher pedestal
    final origin = points.first;
    canvas.drawArc(
      Rect.fromCircle(center: origin, radius: 52),
      -math.pi + 0.18,
      math.pi - 0.36,
      false,
      Paint()
        ..color = CitadelPalette.brassTrim.withOpacity(0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Dotted metallic brass sightline with wall-ricochet reflection segment
    for (int seg = 0; seg < points.length - 1; seg++) {
      final p0 = points[seg];
      final p1 = points[seg + 1];
      final delta = p1 - p0;
      final dist = delta.distance;
      if (dist < 1.0) continue;

      final dir = delta / dist;
      final isReflectionSeg = seg > 0;
      const spacing = 18.0;

      for (double d = 22.0; d < dist - 8.0; d += spacing) {
        final t = d / dist;
        final pos = p0 + dir * d;
        final dotRadius = isReflectionSeg ? (4.4 * (1.0 - t * 0.45)) : 4.6;
        final color = isReflectionSeg
            ? CitadelPalette.royalTeal.withOpacity(0.75 * (1.0 - t * 0.4))
            : CitadelPalette.brassTrim.withOpacity(0.92);

        // Shadow dot
        canvas.drawCircle(
          pos.translate(1, 2),
          dotRadius,
          Paint()..color = const Color(0x221D2929),
        );
        // Brass/Teal jewel dot
        canvas.drawCircle(pos, dotRadius, Paint()..color = color);
        canvas.drawCircle(
          pos.translate(-1.2, -1.2),
          dotRadius * 0.38,
          Paint()..color = Colors.white.withOpacity(0.7),
        );
      }

      // Draw bounce diamond marker at wall ricochet vertex
      if (seg == 0 && points.length > 2) {
        canvas.drawCircle(
          p1,
          8.5,
          Paint()
            ..color = CitadelPalette.topazGold.withOpacity(0.28)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          p1,
          5.5,
          Paint()
            ..color = CitadelPalette.brassTrim
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
    }

    // Target impact reticle ring at end of trajectory
    final endPt = points.last;
    canvas.drawCircle(
      endPt,
      12.0,
      Paint()
        ..color = CitadelPalette.royalTeal.withOpacity(0.22)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      endPt,
      12.0,
      Paint()
        ..color = CitadelPalette.royalTeal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  void _drawLauncherPedestal(Canvas canvas) {
    final pos = Offset(controller.launchX, CitadelPhysicsController.launchY);

    // Gilded pedestal ring on marble floor
    canvas.drawCircle(
      pos.translate(0, 3),
      21.0,
      Paint()
        ..color = const Color(0x201D2929)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(
      pos,
      20.0,
      Paint()
        ..color = CitadelPalette.warmLimestone
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      pos,
      20.0,
      Paint()
        ..color = controller.solarStrikeActive
            ? CitadelPalette.topazGold
            : CitadelPalette.brassTrim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );

    // Resting hero 3D Pearl Sphere on pedestal when aiming
    if (controller.phase == ArenaPhase.aiming) {
      _drawSingle3DSphere(canvas, pos, CitadelPhysicsController.sphereRadius + 1.0);
    }

    // Next-turn landing marker during volley
    if (controller.phase == ArenaPhase.volley && controller.nextLaunchX != null) {
      final landPos =
          Offset(controller.nextLaunchX!, CitadelPhysicsController.launchY);
      canvas.drawCircle(
        landPos,
        14.0,
        Paint()
          ..color = CitadelPalette.royalTeal.withOpacity(0.18)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        landPos,
        14.0,
        Paint()
          ..color = CitadelPalette.royalTeal
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // Volley count badge right beside pedestal
    final countText = '×${controller.totalVolleyBalls}';
    final tp = TextPainter(
      text: TextSpan(
        text: countText,
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: controller.solarStrikeActive
              ? CitadelPalette.topazDark
              : CitadelPalette.royalTeal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final badgeX = (pos.dx + 28 + tp.width > CitadelPhysicsController.boardWidth - 18)
        ? pos.dx - 28 - tp.width
        : pos.dx + 26;
    tp.paint(canvas, Offset(badgeX, pos.dy - tp.height / 2));
  }

  void _drawSpheres(Canvas canvas) {
    for (final sphere in controller.spheres) {
      if (sphere.returned) continue;

      // Translucent prism ribbon trail
      if (sphere.trail.length >= 2 && !sphere.returning) {
        for (int i = 0; i < sphere.trail.length - 1; i++) {
          final frac = (i + 1) / sphere.trail.length;
          final trailColor = controller.solarStrikeActive
              ? CitadelPalette.topazGold.withOpacity(frac * 0.38)
              : CitadelPalette.royalTeal.withOpacity(frac * 0.25);
          canvas.drawLine(
            sphere.trail[i],
            sphere.trail[i + 1],
            Paint()
              ..color = trailColor
              ..strokeWidth = CitadelPhysicsController.sphereRadius * 1.35 * frac
              ..strokeCap = StrokeCap.round,
          );
        }
      }

      _drawSingle3DSphere(
        canvas,
        Offset(sphere.x, sphere.y),
        CitadelPhysicsController.sphereRadius,
      );
    }
  }

  void _drawSingle3DSphere(Canvas canvas, Offset center, double radius) {
    // Soft shadow on marble board
    canvas.drawCircle(
      center.translate(2.5, 5.0),
      radius,
      Paint()
        ..color = const Color(0x321D2929)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );

    // Metallic Pearl / Rose-Gold / Solar Gold 3D Radial Shading
    final colors = controller.solarStrikeActive
        ? const [
            Color(0xFFFFFDF0),
            Color(0xFFF6CC6A),
            CitadelPalette.topazDark,
          ]
        : const [
            CitadelPalette.pearlHighlight,
            CitadelPalette.roseGoldCore,
            CitadelPalette.roseGoldRim,
          ];

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.38, -0.40),
          radius: 0.92,
          colors: colors,
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Crisp jewel rim
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0x551D2929)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Bright specular reflection dot
    canvas.drawCircle(
      center.translate(-radius * 0.34, -radius * 0.36),
      radius * 0.28,
      Paint()..color = Colors.white.withOpacity(0.92),
    );
  }

  void _drawPrismBeams(Canvas canvas) {
    for (final beam in controller.beams) {
      final opacity = beam.opacity;
      if (beam.isRow) {
        final cy = CitadelPhysicsController.topMargin +
            (beam.index + 0.5) * CitadelPhysicsController.cellHeight;
        final outerRect = Rect.fromLTWH(
          8,
          cy - 24 * opacity,
          CitadelPhysicsController.boardWidth - 16,
          48 * opacity,
        );
        canvas.drawRect(
          outerRect,
          Paint()
            ..color = beam.color.withOpacity(0.28 * opacity)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        canvas.drawLine(
          Offset(10, cy),
          Offset(CitadelPhysicsController.boardWidth - 10, cy),
          Paint()
            ..color = Colors.white.withOpacity(0.92 * opacity)
            ..strokeWidth = 7.5 * opacity
            ..strokeCap = StrokeCap.round,
        );
      } else {
        final cx = CitadelPhysicsController.boardPadX +
            (beam.index + 0.5) * CitadelPhysicsController.cellWidth;
        final outerRect = Rect.fromLTWH(
          cx - 24 * opacity,
          CitadelPhysicsController.topMargin,
          48 * opacity,
          CitadelPhysicsController.launchY - CitadelPhysicsController.topMargin,
        );
        canvas.drawRect(
          outerRect,
          Paint()
            ..color = beam.color.withOpacity(0.28 * opacity)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        canvas.drawLine(
          Offset(cx, CitadelPhysicsController.topMargin + 4),
          Offset(cx, CitadelPhysicsController.launchY - 8),
          Paint()
            ..color = Colors.white.withOpacity(0.92 * opacity)
            ..strokeWidth = 7.5 * opacity
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  void _drawParticles(Canvas canvas) {
    for (final p in controller.particles) {
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      if (p.isRing) {
        final radius = p.size * (0.25 + p.progress * 0.85);
        canvas.drawCircle(
          Offset(p.x, p.y),
          radius,
          Paint()
            ..color = p.color.withOpacity(alpha * 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5 * alpha + 1.0,
        );
      } else {
        // Faceted diamond gemstone shard
        canvas.save();
        canvas.translate(p.x, p.y);
        canvas.rotate(p.angle);
        final s = p.size * (0.4 + alpha * 0.6);
        final diamond = Path()
          ..moveTo(0, -s)
          ..lineTo(s * 0.72, 0)
          ..lineTo(0, s)
          ..lineTo(-s * 0.72, 0)
          ..close();
        canvas.drawPath(
          diamond,
          Paint()..color = p.color.withOpacity(alpha),
        );
        canvas.drawPath(
          diamond,
          Paint()
            ..color = Colors.white.withOpacity(alpha * 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        canvas.restore();
      }
    }
  }

  void _drawCallouts(Canvas canvas) {
    for (final c in controller.callouts) {
      final alpha = c.opacity;
      final tp = TextPainter(
        text: TextSpan(
          text: c.text,
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 16.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
            color: c.color.withOpacity(alpha),
            shadows: [
              Shadow(
                color: Colors.white.withOpacity(alpha * 0.9),
                blurRadius: 4,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(c.x - tp.width / 2, c.y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant CitadelBoardPainter oldDelegate) => true;
}
