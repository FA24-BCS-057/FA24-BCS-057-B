import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/citadel_palette.dart';
import '../data/citadel_models.dart';

/// Sculpted 3D Architectural Prism Crest Emblem for the Home Hero & Overlays.
class CitadelPrismCrest extends StatelessWidget {
  const CitadelPrismCrest({super.key, this.size = 112});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CitadelCrestPainter(),
      ),
    );
  }
}

class _CitadelCrestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;

    // Outer ambient shadow
    canvas.drawCircle(
      c.translate(0, 6),
      r * 1.02,
      Paint()
        ..color = const Color(0x280E4D4E)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Ivory & gilded outer medallion
    canvas.drawCircle(
      c,
      r * 1.04,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            CitadelPalette.crispIvory,
            CitadelPalette.warmLimestone,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.04)),
    );
    canvas.drawCircle(
      c,
      r * 1.04,
      Paint()
        ..color = CitadelPalette.brassTrim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    // Faceted 3D Octagonal Gem Crown inside
    final top = Offset(c.dx, c.dy - r * 0.72);
    final right = Offset(c.dx + r * 0.64, c.dy - r * 0.06);
    final bottom = Offset(c.dx, c.dy + r * 0.74);
    final left = Offset(c.dx - r * 0.64, c.dy - r * 0.06);
    final inner = Offset(c.dx, c.dy - r * 0.04);

    // Left-top teal sunlit facet
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(inner.dx, inner.dy)
        ..lineTo(left.dx, left.dy)
        ..close(),
      Paint()..color = const Color(0xFF288B8C),
    );

    // Right-top topaz gold facet
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(inner.dx, inner.dy)
        ..close(),
      Paint()..color = CitadelPalette.topazGold,
    );

    // Bottom-left deep royal teal facet
    canvas.drawPath(
      Path()
        ..moveTo(left.dx, left.dy)
        ..lineTo(inner.dx, inner.dy)
        ..lineTo(bottom.dx, bottom.dy)
        ..close(),
      Paint()..color = CitadelPalette.royalTeal,
    );

    // Bottom-right coral ruby facet
    canvas.drawPath(
      Path()
        ..moveTo(right.dx, right.dy)
        ..lineTo(bottom.dx, bottom.dy)
        ..lineTo(inner.dx, inner.dy)
        ..close(),
      Paint()..color = CitadelPalette.coralRuby,
    );

    // Crisp gilded facet edges
    final outline = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(left.dx, left.dy)
      ..close();
    canvas.drawPath(
      outline,
      Paint()
        ..color = Colors.white.withOpacity(0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Floating rose-gold pearl sphere orbiting top-right
    final orbCenter = Offset(c.dx + r * 0.56, c.dy - r * 0.54);
    canvas.drawCircle(
      orbCenter,
      r * 0.21,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.35),
          colors: [
            CitadelPalette.pearlHighlight,
            CitadelPalette.roseGoldCore,
            CitadelPalette.roseGoldRim,
          ],
        ).createShader(Rect.fromCircle(center: orbCenter, radius: r * 0.21)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Sculpted 3D Beveled Luxury Button with tactile depth shadow.
class CitadelBevelButton extends StatelessWidget {
  const CitadelBevelButton({
    super.key,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.backgroundColor = CitadelPalette.royalTeal,
    this.bevelColor = const Color(0xFF072D2E),
    this.foregroundColor = CitadelPalette.crispIvory,
    this.compact = false,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color bevelColor;
  final Color foregroundColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1.0 : 0.48,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 20,
              vertical: compact ? 11 : 15,
            ),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withOpacity(0.24),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: bevelColor,
                  offset: const Offset(0, 4.5),
                  blurRadius: 0,
                ),
                const BoxShadow(
                  color: Color(0x221D2929),
                  offset: Offset(0, 9),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: foregroundColor, size: compact ? 19 : 23),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: subtitle != null
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CitadelPalette.bodyFont(
                          fontSize: compact ? 14 : 16,
                          fontWeight: FontWeight.w800,
                          color: foregroundColor,
                          letterSpacing: 0.6,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CitadelPalette.bodyFont(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: foregroundColor.withOpacity(0.84),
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
    );
  }
}

/// Architectural Ivory Marble Card with subtle travertine border & soft elevation.
class MarbleCard extends StatelessWidget {
  const MarbleCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor = CitadelPalette.travertineBorder,
    this.backgroundColor = CitadelPalette.crispIvory,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x141D2929),
            offset: Offset(0, 6),
            blurRadius: 16,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Custom-painted miniature 3D gemstone tile preview for the How-to-Play Guide.
class MiniGemTilePreview extends StatelessWidget {
  const MiniGemTilePreview({
    super.key,
    required this.kind,
    this.hp = 12,
    this.size = 54,
  });

  final BrickKind kind;
  final int hp;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MiniGemPreviewPainter(kind: kind, hp: hp),
      ),
    );
  }
}

class _MiniGemPreviewPainter extends CustomPainter {
  _MiniGemPreviewPainter({required this.kind, required this.hp});

  final BrickKind kind;
  final int hp;

  @override
  void paint(Canvas canvas, Size size) {
    if (kind == BrickKind.jadeOrb) {
      final c = Offset(size.width / 2, size.height / 2);
      canvas.drawCircle(
        c,
        size.width * 0.44,
        Paint()..color = CitadelPalette.botanicalJade.withOpacity(0.18),
      );
      canvas.drawCircle(
        c,
        size.width * 0.34,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.35),
            colors: [
              Color(0xFF9DF0D2),
              CitadelPalette.botanicalJade,
              CitadelPalette.jadeDark,
            ],
          ).createShader(Rect.fromCircle(center: c, radius: size.width * 0.34)),
      );
      final tp = TextPainter(
        text: const TextSpan(
          text: '+1',
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy - tp.height / 2));
      return;
    }

    final rect = Rect.fromLTWH(4, 4, size.width - 8, size.height - 13);
    final colors = switch (kind) {
      BrickKind.prismRow => (
          const Color(0xFF4EC5A0),
          CitadelPalette.botanicalJade,
          CitadelPalette.jadeDark,
        ),
      BrickKind.prismColumn => (
          const Color(0xFFA788E6),
          CitadelPalette.royalAmethyst,
          CitadelPalette.amethystDark,
        ),
      BrickKind.rubyDetonator => (
          const Color(0xFFF37D8B),
          CitadelPalette.coralRuby,
          CitadelPalette.rubyDark,
        ),
      BrickKind.armoredPillar => (
          const Color(0xFFF5CA72),
          CitadelPalette.topazGold,
          CitadelPalette.topazDark,
        ),
      _ => (
          const Color(0xFF5DA0C9),
          CitadelPalette.sapphireSlate,
          CitadelPalette.sapphireDark,
        ),
    };

    // 3D base
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.shift(const Offset(0, 6)), const Radius.circular(10)),
      Paint()..color = colors.$3,
    );
    // Face
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(10)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.$1, colors.$2],
        ).createShader(rect),
    );
    // Inner bevel
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(4), const Radius.circular(7)),
      Paint()
        ..color = Colors.white.withOpacity(0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final label = switch (kind) {
      BrickKind.prismRow => '↔',
      BrickKind.prismColumn => '↕',
      BrickKind.rubyDetonator => '✹',
      _ => '$hp',
    };

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: kind == BrickKind.marbleBlock || kind == BrickKind.armoredPillar
              ? 16
              : 18,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Decorative gold star row for stage cards and victory overlays.
class CitadelStarRow extends StatelessWidget {
  const CitadelStarRow({
    super.key,
    required this.earned,
    this.total = 3,
    this.iconSize = 18,
  });

  final int earned;
  final int total;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (index) {
        final filled = index < earned;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            size: iconSize,
            color: filled
                ? CitadelPalette.topazGold
                : CitadelPalette.travertineBorder,
          ),
        );
      }),
    );
  }
}

/// Subtle architectural geometric watermark background for non-arena screens.
class MarbleBackdrop extends StatelessWidget {
  const MarbleBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _MarbleBackdropPainter()),
        ),
        child,
      ],
    );
  }
}

class _MarbleBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            CitadelPalette.alabasterMarble,
            Color(0xFFF3ECE0),
            CitadelPalette.alabasterMarble,
          ],
        ).createShader(rect),
    );

    // Soft decorative compass rings in background
    final ringPaint = Paint()
      ..color = CitadelPalette.brassTrim.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.12),
      math.min(size.width, size.height) * 0.28,
      ringPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 0.85),
      math.min(size.width, size.height) * 0.22,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
