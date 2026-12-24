import 'package:flutter/material.dart';

import '../theme/kinetix_design_system.dart';

enum KinetixButtonVariant {
  primary,
  navy,
  outlined,
  danger,
}

/// Commercial-grade Neo-Bank action button with loading state and crisp geometry.
class KinetixActionButton extends StatelessWidget {
  const KinetixActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.variant = KinetixButtonVariant.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final KinetixButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final bool disabled = onPressed == null || isLoading;

    final Color bgColor;
    final Color fgColor;
    final BorderSide borderSide;

    switch (variant) {
      case KinetixButtonVariant.primary:
        bgColor = KinetixColors.cobaltElectric;
        fgColor = KinetixColors.pureWhite;
        borderSide = BorderSide.none;
      case KinetixButtonVariant.navy:
        bgColor = KinetixColors.midnightNavy;
        fgColor = KinetixColors.pureWhite;
        borderSide = BorderSide.none;
      case KinetixButtonVariant.outlined:
        bgColor = KinetixColors.pureWhite;
        fgColor = KinetixColors.midnightNavy;
        borderSide = const BorderSide(
          color: KinetixColors.slateBorder,
          width: 1.4,
        );
      case KinetixButtonVariant.danger:
        bgColor = KinetixColors.crimsonSoft;
        fgColor = KinetixColors.crimsonError;
        borderSide = BorderSide(
          color: KinetixColors.crimsonError.withOpacity(0.3),
        );
    }

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: disabled ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: fgColor,
          disabledBackgroundColor: bgColor.withOpacity(0.55),
          disabledForegroundColor: fgColor.withOpacity(0.75),
          elevation: variant == KinetixButtonVariant.outlined ? 0 : 1,
          shadowColor: KinetixColors.cobaltElectric.withOpacity(0.25),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: borderSide,
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(fgColor),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 19),
                    const SizedBox(width: 9),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: KinetixTypography.body(
                        15,
                        weight: FontWeight.w700,
                        color: fgColor,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
