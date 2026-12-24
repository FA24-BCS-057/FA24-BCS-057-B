import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme/kinetix_design_system.dart';
import '../validation/credential_validator.dart';

/// Signature KinetixAuth 057 Circular Arc Password Strength Gauge.
///
/// Renders a smooth radial dial (`CustomPainter`) displaying Weak, Fair,
/// Strong, or Fortress strength levels alongside compact live policy chips.
class ArcStrengthDial extends StatelessWidget {
  const ArcStrengthDial({
    super.key,
    required this.report,
  });

  final PasswordStrengthReport report;

  Color _tierColor(PasswordStrengthTier tier) {
    switch (tier) {
      case PasswordStrengthTier.empty:
        return KinetixColors.slateBorder;
      case PasswordStrengthTier.weak:
        return KinetixColors.crimsonError;
      case PasswordStrengthTier.fair:
        return KinetixColors.amberWarning;
      case PasswordStrengthTier.strong:
        return KinetixColors.cobaltElectric;
      case PasswordStrengthTier.fortress:
        return KinetixColors.emeraldSuccess;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = _tierColor(report.tier);
    final percent = (report.score * 100).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KinetixColors.alabasterIce,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: report.tier == PasswordStrengthTier.empty
              ? KinetixColors.slateBorder
              : activeColor.withOpacity(0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: report.score),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            builder: (context, animatedScore, _) {
              return SizedBox(
                width: 82,
                height: 82,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(82, 82),
                      painter: _RadialArcPainter(
                        progress: animatedScore,
                        activeColor: activeColor,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          report.tier == PasswordStrengthTier.empty
                              ? '--'
                              : '$percent%',
                          style: KinetixTypography.mono(
                            13,
                            weight: FontWeight.w700,
                            color: KinetixColors.slateInk,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          report.label.toUpperCase(),
                          style: KinetixTypography.label(
                            8.5,
                            weight: FontWeight.w800,
                            color: report.tier == PasswordStrengthTier.empty
                                ? KinetixColors.slateMuted
                                : activeColor,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'SECURITY STRENGTH',
                      style: KinetixTypography.label(
                        10,
                        weight: FontWeight.w700,
                        color: KinetixColors.slateMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${report.metCoreCriteriaCount}/5 MET',
                      style: KinetixTypography.mono(
                        10,
                        weight: FontWeight.w700,
                        color: report.meetsPolicy
                            ? KinetixColors.emeraldSuccess
                            : KinetixColors.slateMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _RequirementChip(label: '8+ Chars', met: report.hasMinLength),
                    _RequirementChip(label: 'A-Z', met: report.hasUppercase),
                    _RequirementChip(label: 'a-z', met: report.hasLowercase),
                    _RequirementChip(label: '0-9', met: report.hasDigit),
                    _RequirementChip(
                      label: 'Symbol',
                      met: report.hasSpecialChar,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RequirementChip extends StatelessWidget {
  const _RequirementChip({
    required this.label,
    required this.met,
  });

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: met ? KinetixColors.iceTint : KinetixColors.pureWhite,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: met
              ? KinetixColors.glacierCyan.withOpacity(0.6)
              : KinetixColors.slateBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 12,
            color: met ? KinetixColors.cobaltElectric : KinetixColors.slateMuted,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: KinetixTypography.mono(
              10.5,
              weight: FontWeight.w600,
              color: met ? KinetixColors.midnightNavy : KinetixColors.slateMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _RadialArcPainter extends CustomPainter {
  const _RadialArcPainter({
    required this.progress,
    required this.activeColor,
  });

  final double progress;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 7.0;
    const startAngle = 135 * math.pi / 180;
    const sweepMax = 270 * math.pi / 180;

    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    final trackPaint = Paint()
      ..color = KinetixColors.slateBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepMax, false, trackPaint);

    if (progress > 0.01) {
      final valuePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        rect,
        startAngle,
        sweepMax * progress.clamp(0.0, 1.0),
        false,
        valuePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadialArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor;
  }
}
