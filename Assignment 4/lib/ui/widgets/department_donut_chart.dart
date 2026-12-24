import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/botanical_palette.dart';
import '../../data/models/registry_metrics.dart';

/// Signature Department Distribution Donut/Ring Chart painted in Botanical
/// earth tones — distinct from standard bar charts.
class DepartmentDonutChart extends StatelessWidget {
  const DepartmentDonutChart({
    super.key,
    required this.shares,
    required this.totalActive,
    this.onDepartmentTap,
  });

  final List<DepartmentShare> shares;
  final int totalActive;
  final ValueChanged<String>? onDepartmentTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (shares.isEmpty || totalActive == 0) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: BotanicalPalette.sagePanel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: BotanicalPalette.sageBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: BotanicalPalette.cardSurface,
                shape: BoxShape.circle,
                border: Border.all(color: BotanicalPalette.sageBorder),
              ),
              child: const Icon(
                Icons.donut_large_rounded,
                color: BotanicalPalette.sageEmerald,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Department Distribution',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Enroll your first student to populate the botanical department ring.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 360;
        final donutWidget = SizedBox(
          width: 148,
          height: 148,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(148, 148),
                painter: _DonutRingPainter(
                  shares: shares,
                  total: totalActive,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$totalActive',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: BotanicalPalette.pinePrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    totalActive == 1 ? 'Active' : 'Active',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: BotanicalPalette.inkMuted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

        final legendWidget = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < shares.length; i++) ...[
              InkWell(
                onTap: onDepartmentTap == null
                    ? null
                    : () => onDepartmentTap!(shares[i].department),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 5,
                    horizontal: 6,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: BotanicalPalette.chartSlices[
                              i % BotanicalPalette.chartSlices.length],
                          borderRadius: BorderRadius.circular(3.5),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          shares[i].department,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: BotanicalPalette.inkDark,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${shares[i].count}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: BotanicalPalette.pinePrimary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '(${((shares[i].count / totalActive) * 100).round()}%)',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );

        if (isCompact) {
          return Column(
            children: [
              donutWidget,
              const SizedBox(height: 16),
              legendWidget,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            donutWidget,
            const SizedBox(width: 20),
            Expanded(child: legendWidget),
          ],
        );
      },
    );
  }
}

class _DonutRingPainter extends CustomPainter {
  const _DonutRingPainter({
    required this.shares,
    required this.total,
  });

  final List<DepartmentShare> shares;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 22.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Soft parchment base track
    final trackPaint = Paint()
      ..color = BotanicalPalette.sagePanel
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (total <= 0 || shares.isEmpty) return;

    double startAngle = -math.pi / 2;
    final gapRadians = shares.length > 1 ? 0.045 : 0.0;

    for (int i = 0; i < shares.length; i++) {
      final slice = shares[i];
      final fullSweep = (slice.count / total) * (math.pi * 2);
      final drawSweep = math.max(0.02, fullSweep - gapRadians);
      final paint = Paint()
        ..color = BotanicalPalette
            .chartSlices[i % BotanicalPalette.chartSlices.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, startAngle, drawSweep, false, paint);
      startAngle += fullSweep;
    }

    // Subtle inner champagne accent hairline
    final innerHairline = Paint()
      ..color = BotanicalPalette.champagneGold.withOpacity(0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, radius - strokeWidth / 2 - 5, innerHairline);
  }

  @override
  bool shouldRepaint(covariant _DonutRingPainter oldDelegate) {
    return oldDelegate.total != total || oldDelegate.shares != shares;
  }
}
