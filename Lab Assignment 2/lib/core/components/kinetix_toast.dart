import 'package:flutter/material.dart';

import '../theme/kinetix_design_system.dart';

enum KinetixTone { info, success, warning, error }

/// Floating notification helper & reusable inline alert banner.
class KinetixToast {
  const KinetixToast._();

  static void show(
    BuildContext context, {
    required String message,
    KinetixTone tone = KinetixTone.info,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final (bg, iconColor, icon) = switch (tone) {
      KinetixTone.success => (
          KinetixColors.midnightNavy,
          KinetixColors.emeraldSuccess,
          Icons.verified_rounded,
        ),
      KinetixTone.warning => (
          KinetixColors.midnightNavy,
          KinetixColors.amberWarning,
          Icons.warning_amber_rounded,
        ),
      KinetixTone.error => (
          const Color(0xFF3F1218),
          KinetixColors.crimsonError,
          Icons.error_outline_rounded,
        ),
      KinetixTone.info => (
          KinetixColors.midnightNavy,
          KinetixColors.glacierCyan,
          Icons.info_outline_rounded,
        ),
    };

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: bg,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: iconColor.withOpacity(0.4)),
          ),
          content: Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: KinetixTypography.body(
                    13.5,
                    weight: FontWeight.w500,
                    color: KinetixColors.pureWhite,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}

/// Inline status banner used for auth errors, guard alerts, and confirmation notices.
class KinetixInlineBanner extends StatelessWidget {
  const KinetixInlineBanner({
    super.key,
    required this.message,
    this.title,
    this.tone = KinetixTone.error,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? title;
  final KinetixTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final (bg, border, accent, icon) = switch (tone) {
      KinetixTone.success => (
          KinetixColors.emeraldSoft.withOpacity(0.55),
          KinetixColors.emeraldSuccess.withOpacity(0.45),
          const Color(0xFF047857),
          Icons.check_circle_rounded,
        ),
      KinetixTone.warning => (
          KinetixColors.amberSoft.withOpacity(0.65),
          KinetixColors.amberWarning.withOpacity(0.5),
          const Color(0xFFB45309),
          Icons.shield_outlined,
        ),
      KinetixTone.error => (
          KinetixColors.crimsonSoft.withOpacity(0.75),
          KinetixColors.crimsonError.withOpacity(0.45),
          const Color(0xFFB91C1C),
          Icons.gpp_maybe_rounded,
        ),
      KinetixTone.info => (
          KinetixColors.iceTint.withOpacity(0.75),
          KinetixColors.glacierCyan.withOpacity(0.45),
          KinetixColors.midnightNavy,
          Icons.info_outline_rounded,
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: KinetixTypography.body(
                      13.5,
                      weight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  message,
                  style: KinetixTypography.body(
                    13,
                    weight: FontWeight.w500,
                    color: accent,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onAction,
                    child: Text(
                      actionLabel!,
                      style: KinetixTypography.body(
                        13,
                        weight: FontWeight.w700,
                        color: KinetixColors.cobaltElectric,
                      ).copyWith(decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
