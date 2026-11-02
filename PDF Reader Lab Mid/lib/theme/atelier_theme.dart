import 'package:flutter/material.dart';
import '../constants/atelier_palette.dart';

class AtelierTheme057 {
  AtelierTheme057._();

  static ThemeData get lightEditorialTheme {
    final scheme = ColorScheme.light(
      primary: AtelierPalette057.emeraldPrimary,
      onPrimary: Colors.white,
      secondary: AtelierPalette057.tealSecondary,
      onSecondary: Colors.white,
      tertiary: AtelierPalette057.lightMintAccent,
      surface: AtelierPalette057.pureWhiteCard,
      onSurface: AtelierPalette057.darkSlateText,
      error: AtelierPalette057.coralDanger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: AtelierPalette057.softWhiteBg,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: AtelierPalette057.pureWhiteCard,
        foregroundColor: AtelierPalette057.darkSlateText,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        color: AtelierPalette057.pureWhiteCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AtelierPalette057.slateBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AtelierPalette057.pureWhiteCard,
        hintStyle: const TextStyle(
          color: AtelierPalette057.mutedSlateText,
          fontSize: 14,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AtelierPalette057.slateBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AtelierPalette057.slateBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AtelierPalette057.emeraldPrimary,
            width: 1.6,
          ),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: AtelierPalette057.pureWhiteCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AtelierPalette057.darkSlateText,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  static ThemeData get eveningDarkTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: AtelierPalette057.emeraldPrimary,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0F172A),
      fontFamily: 'Roboto',
    );
  }
}
