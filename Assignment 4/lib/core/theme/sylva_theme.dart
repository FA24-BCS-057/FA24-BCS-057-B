import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'botanical_palette.dart';

/// Builds the SylvaAcad 057 Material 3 theme using Plus Jakarta Sans
/// and the Botanical Heritage Registrar visual system.
class SylvaTheme {
  const SylvaTheme._();

  static ThemeData build() {
    final baseTextTheme = GoogleFonts.config.allowRuntimeFetching
        ? GoogleFonts.plusJakartaSansTextTheme()
        : ThemeData.light(useMaterial3: true).textTheme;

    final colorScheme = const ColorScheme.light(
      primary: BotanicalPalette.pinePrimary,
      onPrimary: Colors.white,
      primaryContainer: BotanicalPalette.sagePanel,
      onPrimaryContainer: BotanicalPalette.pinePrimary,
      secondary: BotanicalPalette.sageEmerald,
      onSecondary: Colors.white,
      secondaryContainer: BotanicalPalette.champagneSoft,
      onSecondaryContainer: BotanicalPalette.inkDark,
      tertiary: BotanicalPalette.champagneGold,
      onTertiary: BotanicalPalette.pineDeep,
      surface: BotanicalPalette.cardSurface,
      onSurface: BotanicalPalette.inkDark,
      onSurfaceVariant: BotanicalPalette.inkMuted,
      error: BotanicalPalette.syncFailed,
      onError: Colors.white,
      outline: BotanicalPalette.sageBorder,
      outlineVariant: BotanicalPalette.warmDivider,
    );

    final textTheme = baseTextTheme.copyWith(
      displaySmall: baseTextTheme.displaySmall?.copyWith(
        color: BotanicalPalette.inkDark,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        color: BotanicalPalette.inkDark,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        color: BotanicalPalette.inkDark,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        color: BotanicalPalette.inkDark,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        color: BotanicalPalette.inkDark,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        color: BotanicalPalette.inkDark,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        color: BotanicalPalette.inkDark,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        color: BotanicalPalette.inkMuted,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        color: BotanicalPalette.inkSubtle,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: BotanicalPalette.parchmentBg,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: BotanicalPalette.parchmentBg,
        foregroundColor: BotanicalPalette.pinePrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: BotanicalPalette.pinePrimary,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
      ),
      cardTheme: CardTheme(
        color: BotanicalPalette.cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(
            color: BotanicalPalette.sageBorder,
            width: 1,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BotanicalPalette.cardSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BotanicalPalette.sageBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: BotanicalPalette.sageBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: BotanicalPalette.sageEmerald,
            width: 1.8,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: BotanicalPalette.syncFailed,
            width: 1.2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: BotanicalPalette.syncFailed,
            width: 1.8,
          ),
        ),
        labelStyle: const TextStyle(
          color: BotanicalPalette.inkMuted,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: const TextStyle(color: BotanicalPalette.inkSubtle),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: BotanicalPalette.pinePrimary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BotanicalPalette.pinePrimary,
          side: const BorderSide(color: BotanicalPalette.sageBorder, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: BotanicalPalette.sagePanel,
        selectedColor: BotanicalPalette.pinePrimary,
        labelStyle: textTheme.labelMedium?.copyWith(
          color: BotanicalPalette.pinePrimary,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: BotanicalPalette.sageBorder),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      dividerTheme: const DividerThemeData(
        color: BotanicalPalette.warmDivider,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: BotanicalPalette.pinePrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: BotanicalPalette.cardSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: BotanicalPalette.sageBorder),
        ),
      ),
    );
  }
}
