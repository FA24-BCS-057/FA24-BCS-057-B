// ignore_for_file: deprecated_member_use

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'models/climate_report_057.dart';

/// SkyBreeze 057 — Nordic Matcha, Warm Alabaster Linen & Terracotta Botanical Theme
/// Built for Samiya (FA24-BCS-057) — 100% distinct Scandi-Luxury editorial aesthetic
class SkyBreezeTheme057 {
  static const Color canvasLinen = Color(0xFFF5F1E8);
  static const Color cardIvory = Color(0xFFFFFDF9);
  static const Color softOat = Color(0xFFEBE5D8);
  static const Color forestPine = Color(0xFF18352A);
  static const Color matchaSage = Color(0xFF3B7A57);
  static const Color terracottaPeach = Color(0xFFE06D53);
  static const Color honeyAmber = Color(0xFFD98A2B);
  static const Color berryRose = Color(0xFFC83E5B);
  static const Color charcoalInk = Color(0xFF1C2521);
  static const Color warmStone = Color(0xFF636E68);
  static const Color stoneBorder = Color(0xFFDAD2C4);

  // Legacy aliases for compatibility
  static const Color canvasSky = canvasLinen;
  static const Color cardWhite = cardIvory;
  static const Color royalAzure = matchaSage;
  static const Color deepSapphire = forestPine;
  static const Color breezeTeal = terracottaPeach;
  static const Color warmAmber = honeyAmber;
  static const Color coralRose = berryRose;
  static const Color inkSlate = charcoalInk;
  static const Color mutedSlate = warmStone;
  static const Color softBorder = stoneBorder;

  static LinearGradient getSkyHeaderGradient(String condition) {
    final lower = condition.toLowerCase();
    if (lower.contains('rain') || lower.contains('thunder')) {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF1D3832),
          Color(0xFF2D564C),
          Color(0xFF3E6F62),
        ],
      );
    }
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFF18352A),
        Color(0xFF2D5D46),
        Color(0xFF3B7A57),
      ],
    );
  }

  static BoxDecoration getEditorialCard({
    Color borderColor = stoneBorder,
    double radius = 22,
  }) {
    return BoxDecoration(
      color: cardIvory,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 1.25),
      boxShadow: [
        BoxShadow(
          color: forestPine.withOpacity(0.06),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  static IconData iconForCondition(String condition) {
    final lower = condition.toLowerCase();
    if (lower.contains('clear') || lower.contains('sun')) {
      return Icons.wb_sunny_rounded;
    } else if (lower.contains('rain') || lower.contains('drizzle')) {
      return Icons.umbrella_rounded;
    } else if (lower.contains('thunder')) {
      return Icons.flash_on_rounded;
    } else if (lower.contains('snow')) {
      return Icons.ac_unit_rounded;
    } else if (lower.contains('haze') ||
        lower.contains('mist') ||
        lower.contains('fog')) {
      return Icons.deblur_rounded;
    }
    return Icons.wb_cloudy_rounded;
  }

  static Color accentForCondition(String condition) {
    final lower = condition.toLowerCase();
    if (lower.contains('clear') || lower.contains('sun')) {
      return terracottaPeach;
    } else if (lower.contains('rain') || lower.contains('drizzle')) {
      return matchaSage;
    } else if (lower.contains('thunder')) {
      return berryRose;
    }
    return honeyAmber;
  }
}

class SkyBreezeWeatherIllustration057 extends StatelessWidget {
  final String condition;
  final double size;

  const SkyBreezeWeatherIllustration057({
    super.key,
    required this.condition,
    this.size = 92,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _NordicBotanicalSkyPainter057(condition: condition),
      ),
    );
  }
}

class _NordicBotanicalSkyPainter057 extends CustomPainter {
  final String condition;

  _NordicBotanicalSkyPainter057({required this.condition});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.28;
    final lower = condition.toLowerCase();

    // Warm cream halo
    canvas.drawCircle(
      c,
      size.width * 0.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFDE68A).withOpacity(0.32),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: size.width * 0.45)),
    );

    // Rolling botanical hill silhouettes inside circular badge
    canvas.save();
    canvas.clipPath(
      Path()
        ..addOval(Rect.fromCircle(center: c, radius: size.width * 0.44)),
    );
    final hillPath = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.66,
        size.width,
        size.height * 0.82,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      hillPath,
      Paint()..color = const Color(0xFF4D8B68).withOpacity(0.45),
    );
    canvas.restore();

    if (lower.contains('clear') || lower.contains('sun')) {
      _paintTerracottaSun(canvas, c, r * 1.02);
    } else if (lower.contains('rain') || lower.contains('drizzle')) {
      _paintTerracottaSun(
        canvas,
        Offset(c.dx - r * 0.42, c.dy - r * 0.42),
        r * 0.6,
      );
      _paintLinenCloud(canvas, Offset(c.dx + 4, c.dy - 2), r * 1.05);
      _paintRainStreaks(canvas, c, r);
    } else {
      _paintTerracottaSun(
        canvas,
        Offset(c.dx - r * 0.38, c.dy - r * 0.34),
        r * 0.68,
      );
      _paintLinenCloud(canvas, Offset(c.dx + 5, c.dy + 4), r * 1.04);
    }
  }

  void _paintTerracottaSun(Canvas canvas, Offset center, double radius) {
    final rayPaint = Paint()
      ..color = const Color(0xFFFDE68A)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 10; i++) {
      final a = i * (2 * math.pi / 10);
      final p1 = Offset(
        center.dx + math.cos(a) * (radius * 1.18),
        center.dy + math.sin(a) * (radius * 1.18),
      );
      final p2 = Offset(
        center.dx + math.cos(a) * (radius * 1.44),
        center.dy + math.sin(a) * (radius * 1.44),
      );
      canvas.drawLine(p1, p2, rayPaint);
    }

    final sunPaint = Paint()
      ..shader = const RadialGradient(
        colors: [
          Color(0xFFFEF3C7),
          Color(0xFFF59E0B),
          Color(0xFFE06D53),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, sunPaint);
  }

  void _paintLinenCloud(Canvas canvas, Offset center, double scale) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            center.dx - scale * 0.85,
            center.dy - scale * 0.12,
            center.dx + scale * 0.85,
            center.dy + scale * 0.44,
          ),
          Radius.circular(scale * 0.35),
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(center.dx - scale * 0.32, center.dy - scale * 0.16),
          radius: scale * 0.44,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(center.dx + scale * 0.22, center.dy - scale * 0.25),
          radius: scale * 0.5,
        ),
      );

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFDF9), Color(0xFFEBE5D8)],
        ).createShader(Rect.fromCircle(center: center, radius: scale)),
    );
  }

  void _paintRainStreaks(Canvas canvas, Offset center, double r) {
    final paint = Paint()
      ..color = const Color(0xFFA7F3D0)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (int i = -1; i <= 1; i++) {
      final p1 = Offset(center.dx + i * (r * 0.45), center.dy + r * 0.62);
      final p2 = Offset(p1.dx - r * 0.16, p1.dy + r * 0.42);
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _NordicBotanicalSkyPainter057 oldDelegate) =>
      oldDelegate.condition != condition;
}

/// Interactive Scandi-Botanical 24-Hour Temperature Wave & Precipitation Chart
class NordicHourlyWaveCard057 extends StatelessWidget {
  final List<HourlySlot057> slots;
  final bool fahrenheit;
  final int activeSlot;
  final ValueChanged<int> onTapSlot;

  const NordicHourlyWaveCard057({
    super.key,
    required this.slots,
    required this.fahrenheit,
    required this.activeSlot,
    required this.onTapSlot,
  });

  @override
  Widget build(BuildContext context) {
    if (slots.isEmpty) return const SizedBox.shrink();
    final current = slots[activeSlot.clamp(0, slots.length - 1)];
    final tempVal =
        fahrenheit ? (current.tempC * 9 / 5) + 32 : current.tempC;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: SkyBreezeTheme057.getEditorialCard(radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.insights_rounded,
                    color: SkyBreezeTheme057.matchaSage,
                    size: 18,
                  ),
                  SizedBox(width: 7),
                  Text(
                    'Hourly Climate Ribbon & Curve',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: SkyBreezeTheme057.charcoalInk,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: SkyBreezeTheme057.softOat,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${current.label}: ${tempVal.toStringAsFixed(1)}${fahrenheit ? "°F" : "°C"} • ${current.condition}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: SkyBreezeTheme057.forestPine,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 116,
            width: double.infinity,
            child: CustomPaint(
              painter: _NordicWaveChartPainter057(
                slots: slots,
                fahrenheit: fahrenheit,
                activeSlot: activeSlot,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(slots.length, (i) {
              final s = slots[i];
              final sel = i == activeSlot;
              return GestureDetector(
                onTap: () => onTapSlot(i),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: sel
                        ? SkyBreezeTheme057.forestPine
                        : SkyBreezeTheme057.softOat.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        SkyBreezeTheme057.iconForCondition(s.condition),
                        size: 15,
                        color: sel
                            ? const Color(0xFFFDE68A)
                            : SkyBreezeTheme057.matchaSage,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        i == 0 ? 'Now' : s.label,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: sel
                              ? Colors.white
                              : SkyBreezeTheme057.charcoalInk,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _NordicWaveChartPainter057 extends CustomPainter {
  final List<HourlySlot057> slots;
  final bool fahrenheit;
  final int activeSlot;

  _NordicWaveChartPainter057({
    required this.slots,
    required this.fahrenheit,
    required this.activeSlot,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (slots.length < 2) return;
    final temps = slots
        .map((e) => fahrenheit ? (e.tempC * 9 / 5) + 32 : e.tempC)
        .toList();
    double minT = temps.reduce(math.min);
    double maxT = temps.reduce(math.max);
    if ((maxT - minT).abs() < 1) {
      maxT += 2;
      minT -= 2;
    }

    const padTop = 22.0;
    const padBot = 10.0;
    final h = size.height - padTop - padBot;
    final dx = size.width / (temps.length - 1);

    final pts = <Offset>[];
    for (int i = 0; i < temps.length; i++) {
      final norm = (temps[i] - minT) / (maxT - minT);
      pts.add(Offset(i * dx, padTop + h * (1.0 - norm)));
    }

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final mx = (p0.dx + p1.dx) / 2;
      path.cubicTo(mx, p0.dy, mx, p1.dy, p1.dx, p1.dy);
    }

    final area = Path.from(path)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            SkyBreezeTheme057.matchaSage.withOpacity(0.28),
            SkyBreezeTheme057.terracottaPeach.withOpacity(0.05),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = SkyBreezeTheme057.matchaSage
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    for (int i = 0; i < pts.length; i++) {
      final p = pts[i];
      final sel = i == activeSlot;
      canvas.drawCircle(
        p,
        sel ? 5.5 : 3.5,
        Paint()
          ..color = sel
              ? SkyBreezeTheme057.terracottaPeach
              : SkyBreezeTheme057.forestPine,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '${temps[i].round()}°',
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: sel ? 11.5 : 10,
            fontWeight: FontWeight.w900,
            color: sel
                ? SkyBreezeTheme057.terracottaPeach
                : SkyBreezeTheme057.charcoalInk,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          (p.dx - tp.width / 2).clamp(0.0, size.width - tp.width),
          p.dy - 18,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NordicWaveChartPainter057 oldDelegate) => true;
}

/// Circular Radial Dials for Humidity, Barometric Pressure & Daylight Cycle
class NordicRadialGaugesRow057 extends StatelessWidget {
  final ClimateReport057 report;

  const NordicRadialGaugesRow057({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildRadialCard(
            title: 'Humidity Index',
            valueLabel: '${report.humidity}%',
            subLabel: report.humidity < 60 ? 'Balanced Air' : 'Moist Breeze',
            progress: (report.humidity / 100.0).clamp(0.08, 1.0),
            accent: SkyBreezeTheme057.matchaSage,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildRadialCard(
            title: 'Barometer',
            valueLabel: report.pressureHpa.toString(),
            subLabel: 'hPa Standard',
            progress: ((report.pressureHpa - 980) / 60.0).clamp(0.15, 0.95),
            accent: SkyBreezeTheme057.terracottaPeach,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildRadialCard(
            title: 'Wind Breeze',
            valueLabel: '${report.windSpeed.toStringAsFixed(1)}',
            subLabel: 'm/s Velocity',
            progress: (report.windSpeed / 12.0).clamp(0.15, 0.95),
            accent: SkyBreezeTheme057.honeyAmber,
          ),
        ),
      ],
    );
  }

  Widget _buildRadialCard({
    required String title,
    required String valueLabel,
    required String subLabel,
    required double progress,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: SkyBreezeTheme057.getEditorialCard(radius: 20),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: SkyBreezeTheme057.warmStone,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: 64,
            height: 64,
            child: CustomPaint(
              painter: _RadialDialPainter057(
                progress: progress,
                accent: accent,
              ),
              child: Center(
                child: Text(
                  valueLabel,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subLabel,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: SkyBreezeTheme057.charcoalInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _RadialDialPainter057 extends CustomPainter {
  final double progress;
  final Color accent;

  _RadialDialPainter057({required this.progress, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = SkyBreezeTheme057.softOat
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RadialDialPainter057 oldDelegate) =>
      oldDelegate.progress != progress;
}
