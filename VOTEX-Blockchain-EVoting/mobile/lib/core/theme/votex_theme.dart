import 'package:flutter/material.dart';

/// Multi-Layered Luxury Dark Digital Democracy Design Tokens
class VotexColors {
  // Primary Canvas Layers
  static const Color deepObsidian = Color(0xFF080B16);
  static const Color midnightBlue = Color(0xFF0C1224);

  // Secondary & Elevated Surfaces
  static const Color darkNavy = Color(0xFF141D35);
  static const Color deepIndigo = Color(0xFF1C2345);
  static const Color elevatedSlate = Color(0xFF252D49);
  static const Color borderSubtle = Color(0xFF273255);
  static const Color borderGlow = Color(0xFF3E4C7A);

  // Signature Futuristic Accents
  static const Color electricViolet = Color(0xFF9B6BFF);
  static const Color neonCyan = Color(0xFF36D9F5);
  static const Color royalBlue = Color(0xFF5278FF);
  static const Color richMagenta = Color(0xFFD66CFF);
  static const Color emerald = Color(0xFF26D6A0);
  static const Color champagneGold = Color(0xFFE8C47A);

  // Typography
  static const Color primaryText = Color(0xFFF5F3FF);
  static const Color secondaryText = Color(0xFFA7B0C5);
  static const Color mutedText = Color(0xFF6B7694);

  // Semantic Status
  static const Color success = emerald;
  static const Color warning = champagneGold;
  static const Color danger = Color(0xFFFF5C7C);

  // Compatibility Aliases
  static const Color bgPrimary = deepObsidian;
  static const Color bgSecondary = midnightBlue;
  static const Color cardSurface = darkNavy;
  static const Color elevatedSurface = deepIndigo;
  static const Color electricPurple = electricViolet;
  static const Color tealAccent = emerald;
  static const Color goldAccent = champagneGold;
  static const Color midnightNavy = midnightBlue;
  static const Color royalIndigo = royalBlue;
  static const Color electricTeal = emerald;
  static const Color softGold = champagneGold;
  static const Color pureWhite = primaryText;
  static const Color inkMuted = secondaryText;
  static const Color borderLight = borderSubtle;
  static const Color darkCanvas = deepObsidian;
  static const Color darkSurface = darkNavy;
  static const Color darkSurfaceElevated = elevatedSlate;
  static const Color darkBorder = borderSubtle;

  // Curated Multi-Stop Gradients
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1A2044),
      Color(0xFF131B38),
      Color(0xFF0E233A),
    ],
  );

  static const LinearGradient indigoVioletGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF5278FF),
      Color(0xFF9B6BFF),
    ],
  );

  static const LinearGradient royalCyanGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF5278FF),
      Color(0xFF36D9F5),
    ],
  );

  static const LinearGradient violetMagentaGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF9B6BFF),
      Color(0xFFD66CFF),
    ],
  );

  static const LinearGradient primaryCtaGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF7B5CFF),
      Color(0xFF5278FF),
      Color(0xFF36D9F5),
    ],
  );

  static const LinearGradient emeraldCyanGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF26D6A0),
      Color(0xFF36D9F5),
    ],
  );

  static const LinearGradient cardSheenGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1B2444),
      Color(0xFF121A31),
    ],
  );
}

class VotexSpacing {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 30;
}

class VotexRadius {
  static const double sm = 12;
  static const double md = 18;
  static const double lg = 24;
  static const double xl = 30;
}

class VotexMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 360);
  static const Duration slow = Duration(milliseconds: 580);
  static const Curve smooth = Curves.easeOutCubic;
  static const Curve spring = Curves.easeOutBack;
}

class VotexTypography {
  static const List<String> _displayFallback = [
    'Segoe UI',
    'Roboto',
    'SF Pro Display',
    'sans-serif',
  ];
  static const List<String> _sansFallback = [
    'Segoe UI',
    'Roboto',
    'SF Pro Text',
    'sans-serif',
  ];
  static const List<String> _monoFallback = [
    'Consolas',
    'Roboto Mono',
    'Menlo',
    'monospace',
  ];

  static TextStyle display({
    double? fontSize,
    FontWeight? fontWeight,
    double? letterSpacing,
    Color? color,
    double? height,
  }) =>
      TextStyle(
        fontFamily: 'VotexDisplay',
        fontFamilyFallback: _displayFallback,
        fontSize: fontSize,
        fontWeight: fontWeight ?? FontWeight.w700,
        letterSpacing: letterSpacing ?? -0.4,
        color: color ?? VotexColors.primaryText,
        height: height,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle sans({
    double? fontSize,
    FontWeight? fontWeight,
    double? letterSpacing,
    Color? color,
    double? height,
  }) =>
      TextStyle(
        fontFamily: 'VotexSans',
        fontFamilyFallback: _sansFallback,
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        color: color,
        height: height,
      );

  static TextStyle body({
    double? fontSize,
    FontWeight? fontWeight,
    double? letterSpacing,
    Color? color,
    double? height,
  }) =>
      TextStyle(
        fontFamily: 'VotexSans',
        fontFamilyFallback: _sansFallback,
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        color: color,
        height: height,
      );

  static TextStyle mono({
    double? fontSize,
    FontWeight? fontWeight,
    double? letterSpacing,
    Color? color,
    double? height,
  }) =>
      TextStyle(
        fontFamily: 'VotexMono',
        fontFamilyFallback: _monoFallback,
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        color: color,
        height: height,
      );
}

class VotexTheme {
  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    const scheme = ColorScheme.dark(
      primary: VotexColors.electricViolet,
      onPrimary: VotexColors.primaryText,
      secondary: VotexColors.neonCyan,
      onSecondary: VotexColors.deepObsidian,
      tertiary: VotexColors.champagneGold,
      surface: VotexColors.darkNavy,
      onSurface: VotexColors.primaryText,
      error: VotexColors.danger,
      outline: VotexColors.borderSubtle,
    );

    final textTheme = base.textTheme.copyWith(
      displaySmall: VotexTypography.display(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        color: VotexColors.primaryText,
      ),
      headlineMedium: VotexTypography.display(
        fontSize: 25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: VotexColors.primaryText,
      ),
      headlineSmall: VotexTypography.display(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: VotexColors.primaryText,
      ),
      titleLarge: VotexTypography.sans(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: VotexColors.primaryText,
      ),
      titleMedium: VotexTypography.sans(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: VotexColors.primaryText,
      ),
      bodyLarge: VotexTypography.body(
        fontSize: 15,
        height: 1.55,
        color: VotexColors.primaryText,
      ),
      bodyMedium: VotexTypography.body(
        fontSize: 13.5,
        height: 1.5,
        color: VotexColors.secondaryText,
      ),
      labelLarge: VotexTypography.sans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: VotexColors.deepObsidian,
      canvasColor: VotexColors.midnightBlue,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: VotexColors.primaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        color: VotexColors.darkNavy,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: VotexColors.borderSubtle, width: 1),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: VotexColors.deepIndigo,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: const BorderSide(color: VotexColors.borderGlow, width: 1.2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: VotexColors.deepIndigo,
        selectedColor: VotexColors.electricViolet.withOpacity(0.28),
        side: const BorderSide(color: VotexColors.borderSubtle),
        checkmarkColor: VotexColors.neonCyan,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: VotexTypography.sans(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: VotexColors.primaryText,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: VotexColors.deepIndigo.withOpacity(0.85),
        labelStyle: const TextStyle(color: VotexColors.secondaryText),
        hintStyle: const TextStyle(color: VotexColors.mutedText),
        prefixIconColor: VotexColors.secondaryText,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: VotexColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: VotexColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: VotexColors.neonCyan, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: VotexColors.danger),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: VotexColors.electricViolet,
          foregroundColor: VotexColors.primaryText,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          textStyle: VotexTypography.sans(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: VotexColors.primaryText,
          side: const BorderSide(color: VotexColors.borderGlow, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: VotexColors.neonCyan,
          textStyle: VotexTypography.sans(fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: VotexColors.elevatedSlate,
        contentTextStyle: VotexTypography.sans(color: VotexColors.primaryText),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: VotexColors.borderGlow),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(
        color: VotexColors.borderSubtle,
        thickness: 1,
      ),
    );
  }

  static ThemeData light() => dark();
}
