import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Light Luxury Architectural Gemstone 3D Tabletop color system
/// for PrismCitadel 3D 057.
class CitadelPalette {
  CitadelPalette._();

  // Architectural Surfaces
  static const Color alabasterMarble = Color(0xFFF7F3EB);
  static const Color crispIvory = Color(0xFFFFFFFF);
  static const Color warmLimestone = Color(0xFFEDE6D9);
  static const Color travertineBorder = Color(0xFFDAD0BE);
  static const Color brassTrim = Color(0xFFC89632);
  static const Color brassLight = Color(0xFFE7C26E);

  // Jewel & Accent Colors
  static const Color royalTeal = Color(0xFF0E4D4E);
  static const Color tealLight = Color(0xFF1F7475);
  static const Color coralRuby = Color(0xFFE05263);
  static const Color rubyDark = Color(0xFF9F293B);
  static const Color topazGold = Color(0xFFE5A93B);
  static const Color topazDark = Color(0xFFA97114);
  static const Color royalAmethyst = Color(0xFF7C5CBF);
  static const Color amethystDark = Color(0xFF4F3589);
  static const Color botanicalJade = Color(0xFF2E8B6E);
  static const Color jadeDark = Color(0xFF1A5E48);
  static const Color sapphireSlate = Color(0xFF3A7CA5);
  static const Color sapphireDark = Color(0xFF22506E);

  // Typography & Ink
  static const Color charcoalInk = Color(0xFF1D2929);
  static const Color slateMuted = Color(0xFF5C6C6C);
  static const Color mistDivider = Color(0xFFE4DDD0);

  // Sphere Metallic Pearl & Rose-Gold
  static const Color pearlHighlight = Color(0xFFFFFDF9);
  static const Color roseGoldCore = Color(0xFFF3C6B8);
  static const Color roseGoldRim = Color(0xFFB86C5C);

  /// Safe text style helper that respects [GoogleFonts.config.allowRuntimeFetching].
  /// When runtime fetching is disabled (e.g., offline tests / screenshots),
  /// falls back cleanly to system/Roboto without throwing network errors.
  static TextStyle displayFont({
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w700,
    Color color = charcoalInk,
    double letterSpacing = 0.4,
    double? height,
  }) {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return TextStyle(
        fontFamily: 'Roboto',
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );
    }
    return GoogleFonts.cinzel(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle bodyFont({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
    Color color = charcoalInk,
    double letterSpacing = 0.1,
    double? height,
  }) {
    if (!GoogleFonts.config.allowRuntimeFetching) {
      return TextStyle(
        fontFamily: 'Roboto',
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );
    }
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static ThemeData buildTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: royalTeal,
      brightness: Brightness.light,
      surface: alabasterMarble,
      primary: royalTeal,
      secondary: topazGold,
      tertiary: coralRuby,
      onSurface: charcoalInk,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: alabasterMarble,
      appBarTheme: AppBarTheme(
        backgroundColor: alabasterMarble,
        foregroundColor: charcoalInk,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: displayFont(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: charcoalInk,
          letterSpacing: 1.0,
        ),
      ),
      cardTheme: CardTheme(
        color: crispIvory,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: travertineBorder, width: 1.2),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? crispIvory
              : slateMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? royalTeal
              : warmLimestone;
        }),
      ),
    );
  }

  /// Returns a 3-tone jewel palette (topHighlight, face, deepBevel) based on HP tier.
  static ({Color light, Color face, Color bevel}) gemColorsForHp(int hp) {
    if (hp <= 3) {
      return (
        light: const Color(0xFF53B898),
        face: botanicalJade,
        bevel: jadeDark,
      );
    } else if (hp <= 7) {
      return (
        light: const Color(0xFF5DA0C9),
        face: sapphireSlate,
        bevel: sapphireDark,
      );
    } else if (hp <= 14) {
      return (
        light: const Color(0xFFF3C668),
        face: topazGold,
        bevel: topazDark,
      );
    } else if (hp <= 24) {
      return (
        light: const Color(0xFFA284DF),
        face: royalAmethyst,
        bevel: amethystDark,
      );
    } else if (hp <= 40) {
      return (
        light: const Color(0xFFF07B89),
        face: coralRuby,
        bevel: rubyDark,
      );
    } else {
      return (
        light: const Color(0xFF287D7E),
        face: royalTeal,
        bevel: const Color(0xFF072D2E),
      );
    }
  }
}
