import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// KinetixAuth 057 — Architectural Neo-Bank Identity Suite Design System.
///
/// Palette:
/// - Primary: Midnight Sapphire Navy (`#071426`)
/// - Secondary: Cobalt Electric (`#2563EB`)
/// - Background: Alabaster Ice (`#F8FAFC`)
/// - Accent: Glacier Cyan (`#06B6D4`) & Ice Tint (`#E0F2FE`)
class KinetixColors {
  const KinetixColors._();

  static const Color midnightNavy = Color(0xFF071426);
  static const Color navyElevated = Color(0xFF0E2240);
  static const Color navySurface = Color(0xFF132C52);
  static const Color navyLine = Color(0xFF1F3D68);

  static const Color cobaltElectric = Color(0xFF2563EB);
  static const Color cobaltDeep = Color(0xFF1D4ED8);
  static const Color cobaltSoft = Color(0xFFDBEAFE);

  static const Color alabasterIce = Color(0xFFF8FAFC);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color surfaceTint = Color(0xFFF1F5F9);

  static const Color glacierCyan = Color(0xFF06B6D4);
  static const Color iceTint = Color(0xFFE0F2FE);

  static const Color slateInk = Color(0xFF0F172A);
  static const Color slateBody = Color(0xFF334155);
  static const Color slateMuted = Color(0xFF64748B);
  static const Color slateBorder = Color(0xFFE2E8F0);

  static const Color emeraldSuccess = Color(0xFF10B981);
  static const Color emeraldSoft = Color(0xFFD1FAE5);
  static const Color amberWarning = Color(0xFFF59E0B);
  static const Color amberSoft = Color(0xFFFEF3C7);
  static const Color crimsonError = Color(0xFFEF4444);
  static const Color crimsonSoft = Color(0xFFFEE2E2);
}

class KinetixTypography {
  const KinetixTypography._();

  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w800,
    Color color = KinetixColors.slateInk,
    double letterSpacing = -0.7,
    double? height,
  }) {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height ?? 1.15,
      );
    }
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height ?? 1.15,
    );
  }

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = KinetixColors.slateBody,
    double? height,
    double letterSpacing = -0.1,
  }) {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height ?? 1.45,
        letterSpacing: letterSpacing,
      );
    }
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height ?? 1.45,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle label(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color = KinetixColors.slateMuted,
    double letterSpacing = 0.6,
  }) {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
      );
    }
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = KinetixColors.slateInk,
    double letterSpacing = 0.2,
  }) {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
      );
    }
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}

class KinetixTheme {
  const KinetixTheme._();

  static ThemeData buildLightTheme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: KinetixColors.alabasterIce,
      colorScheme: const ColorScheme.light(
        primary: KinetixColors.midnightNavy,
        secondary: KinetixColors.cobaltElectric,
        tertiary: KinetixColors.glacierCyan,
        surface: KinetixColors.pureWhite,
        error: KinetixColors.crimsonError,
        onPrimary: KinetixColors.pureWhite,
        onSecondary: KinetixColors.pureWhite,
        onSurface: KinetixColors.slateInk,
      ),
    );

    final baseText = GoogleFonts.config.allowRuntimeFetching
        ? GoogleFonts.interTextTheme(base.textTheme)
        : base.textTheme.apply(fontFamily: 'Inter');
    final textTheme = baseText.copyWith(
      headlineLarge: KinetixTypography.display(28),
      headlineMedium: KinetixTypography.display(24),
      headlineSmall: KinetixTypography.display(20, weight: FontWeight.w700),
      titleLarge: KinetixTypography.display(18, weight: FontWeight.w700),
      titleMedium: KinetixTypography.body(16, weight: FontWeight.w600),
      bodyLarge: KinetixTypography.body(15),
      bodyMedium: KinetixTypography.body(14),
      bodySmall: KinetixTypography.body(12, color: KinetixColors.slateMuted),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: KinetixColors.midnightNavy,
        foregroundColor: KinetixColors.pureWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: KinetixTypography.display(
          18,
          weight: FontWeight.w700,
          color: KinetixColors.pureWhite,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: KinetixColors.slateBorder,
        thickness: 1,
        space: 1,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: const BorderSide(color: KinetixColors.slateMuted, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return KinetixColors.cobaltElectric;
          }
          return Colors.transparent;
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return KinetixColors.pureWhite;
          }
          return KinetixColors.slateMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return KinetixColors.cobaltElectric;
          }
          return KinetixColors.slateBorder;
        }),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: KinetixColors.pureWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
