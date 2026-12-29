import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/votex_models.dart';
import '../motion/scroll_animations.dart';
import '../theme/votex_theme.dart';

/// Dual-ring concentric futuristic turnout gauge with luminous sweep arc.
class VotexTurnoutRing extends StatelessWidget {
  final double percentage;
  final String label;
  final double size;

  const VotexTurnoutRing({
    super.key,
    required this.percentage,
    this.label = 'Turnout',
    this.size = 132,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = percentage.clamp(0.0, 100.0);
    return VotexScrollReveal(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: clamped),
        duration: const Duration(milliseconds: 1050),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    size: Size(size, size),
                    painter: _ConcentricRingPainter(progress: value / 100.0),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${value.toStringAsFixed(0)}%',
                      style: VotexTypography.display(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: VotexColors.primaryText,
                      ),
                    ),
                    Text(
                      label.toUpperCase(),
                      style: VotexTypography.sans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: VotexColors.neonCyan,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ConcentricRingPainter extends CustomPainter {
  final double progress;
  _ConcentricRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = (size.width / 2) - 10;
    final innerRadius = outerRadius - 12;

    // Subtle inner decorative ring
    canvas.drawCircle(
      center,
      innerRadius,
      Paint()
        ..color = VotexColors.borderSubtle.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Outer track
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = VotexColors.deepIndigo
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10,
    );

    final rect = Rect.fromCircle(center: center, radius: outerRadius);
    final sweep = math.pi * 2 * progress;

    // Soft glow under progress arc
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = VotexColors.neonCyan.withOpacity(0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Crisp multi-stop gradient arc
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = const SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: math.pi * 1.5,
          colors: [
            VotexColors.electricViolet,
            VotexColors.royalBlue,
            VotexColors.neonCyan,
            VotexColors.emerald,
          ],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ConcentricRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Futuristic Ranked Candidate Tally Bar Chart with Glass Tracks & Gradient Fill.
class VotexCandidateBarChart extends StatelessWidget {
  final List<CandidateTallyModel> tallies;
  final String? winnerCandidateId;

  const VotexCandidateBarChart({
    super.key,
    required this.tallies,
    this.winnerCandidateId,
  });

  @override
  Widget build(BuildContext context) {
    if (tallies.isEmpty) return const SizedBox.shrink();
    final maxVotes = tallies.map((t) => t.votes).fold<int>(1, math.max);

    return Column(
      children: tallies.asMap().entries.map((entry) {
        final idx = entry.key;
        final t = entry.value;
        final isWinner =
            winnerCandidateId != null && t.candidateId == winnerCandidateId;
        final gradient = isWinner
            ? VotexColors.royalCyanGradient
            : idx % 3 == 0
                ? VotexColors.indigoVioletGradient
                : idx % 3 == 1
                    ? VotexColors.violetMagentaGradient
                    : VotexColors.emeraldCyanGradient;
        final accent = isWinner
            ? VotexColors.neonCyan
            : idx % 3 == 0
                ? VotexColors.electricViolet
                : idx % 3 == 1
                    ? VotexColors.richMagenta
                    : VotexColors.emerald;

        return VotexScrollReveal(
          delay: Duration(milliseconds: idx * 70),
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: VotexColors.deepIndigo.withOpacity(0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isWinner
                    ? VotexColors.neonCyan.withOpacity(0.45)
                    : VotexColors.borderSubtle,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        gradient: gradient,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: isWinner
                          ? const Icon(Icons.emoji_events_rounded,
                              size: 16, color: VotexColors.deepObsidian)
                          : Text(
                              '#${idx + 1}',
                              style: VotexTypography.sans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: VotexColors.primaryText,
                              ),
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.fullName,
                            style: Theme.of(context).textTheme.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            t.partyName,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: accent.withOpacity(0.35)),
                      ),
                      child: Text(
                        '${t.votes} votes • ${t.percentage.toStringAsFixed(1)}%',
                        style: VotexTypography.sans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: t.votes / maxVotes),
                  duration: Duration(milliseconds: 700 + idx * 110),
                  curve: Curves.easeOutCubic,
                  builder: (context, ratio, _) => Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: VotexColors.midnightBlue,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: ratio.clamp(0.04, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: gradient,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Smooth Enterprise Bezier Spline Area Chart for Participation Momentum.
class VotexActivityAreaChart extends StatelessWidget {
  final List<double> points;
  final List<String> labels;
  final String title;
  final String subtitle;

  const VotexActivityAreaChart({
    super.key,
    required this.points,
    required this.labels,
    this.title = 'Participation Momentum',
    this.subtitle = 'Hourly verified turnout velocity across active pools',
  });

  @override
  Widget build(BuildContext context) {
    return VotexScrollReveal(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: VotexColors.cardSheenGradient,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: VotexColors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: VotexColors.emerald.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'LIVE TREND',
                    style: VotexTypography.sans(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: VotexColors.emerald,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 150,
              width: double.infinity,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1000),
                curve: Curves.easeOutCubic,
                builder: (_, reveal, __) => RepaintBoundary(
                  child: CustomPaint(
                    painter: _SplineAreaPainter(points: points, reveal: reveal),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: labels
                  .map(
                    (l) => Text(
                      l,
                      style: const TextStyle(
                        fontSize: 11,
                        color: VotexColors.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplineAreaPainter extends CustomPainter {
  final List<double> points;
  final double reveal;

  _SplineAreaPainter({required this.points, required this.reveal});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final maxVal = points.reduce(math.max).clamp(1.0, double.infinity);

    // Subtle horizontal grid lines
    final gridPaint = Paint()
      ..color = VotexColors.borderSubtle.withOpacity(0.45)
      ..strokeWidth = 1;
    for (int g = 0; g <= 3; g++) {
      final y = size.height * (g / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final coords = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = size.width * (i / (points.length - 1));
      final normalized = (points[i] / maxVal) * reveal;
      final y = size.height - (normalized * (size.height - 16)) - 8;
      coords.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 0; i < coords.length - 1; i++) {
      final curr = coords[i];
      final next = coords[i + 1];
      final ctrlX = (curr.dx + next.dx) / 2;
      linePath.cubicTo(ctrlX, curr.dy, ctrlX, next.dy, next.dx, next.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            VotexColors.electricViolet.withOpacity(0.32),
            VotexColors.neonCyan.withOpacity(0.08),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..shader = VotexColors.primaryCtaGradient
            .createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );

    // Glowing terminal point
    final last = coords.last;
    canvas.drawCircle(
      last,
      7,
      Paint()..color = VotexColors.neonCyan.withOpacity(0.28),
    );
    canvas.drawCircle(last, 4, Paint()..color = VotexColors.neonCyan);
  }

  @override
  bool shouldRepaint(covariant _SplineAreaPainter oldDelegate) =>
      oldDelegate.reveal != reveal || oldDelegate.points != points;
}

/// Enterprise Segmented Breakdown Bar (Approved / Pending / Rejected).
class VotexVerificationBreakdownBar extends StatelessWidget {
  final int approved;
  final int pending;
  final int rejected;

  const VotexVerificationBreakdownBar({
    super.key,
    required this.approved,
    required this.pending,
    required this.rejected,
  });

  @override
  Widget build(BuildContext context) {
    final total = math.max(1, approved + pending + rejected);
    return VotexScrollReveal(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: VotexColors.cardSheenGradient,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: VotexColors.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Citizen Verification Health',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Real-time distribution across $total citizen applications',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 14,
                child: Row(
                  children: [
                    if (approved > 0)
                      Expanded(
                        flex: approved,
                        child: Container(color: VotexColors.emerald),
                      ),
                    if (pending > 0)
                      Expanded(
                        flex: pending,
                        child: Container(color: VotexColors.champagneGold),
                      ),
                    if (rejected > 0)
                      Expanded(
                        flex: rejected,
                        child: Container(color: VotexColors.danger),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                _LegendDot('Verified', approved, VotexColors.emerald),
                _LegendDot('Pending', pending, VotexColors.champagneGold),
                _LegendDot('Rejected', rejected, VotexColors.danger),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _LegendDot(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(
          '$label: ',
          style: const TextStyle(color: VotexColors.secondaryText, fontSize: 12.5),
        ),
        Text(
          '$count',
          style: const TextStyle(
              color: VotexColors.primaryText,
              fontWeight: FontWeight.w700,
              fontSize: 12.5),
        ),
      ],
    );
  }
}
