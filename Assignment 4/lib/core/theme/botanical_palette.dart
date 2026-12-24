import 'package:flutter/material.dart';

/// Botanical Heritage Registrar Palette for SylvaAcad 057.
/// Strictly forest/botanical/parchment/gold earth tones with zero blue hues.
class BotanicalPalette {
  const BotanicalPalette._();

  // Brand Core
  static const Color pinePrimary = Color(0xFF123524);
  static const Color pineDeep = Color(0xFF0C261A);
  static const Color sageEmerald = Color(0xFF267352);
  static const Color sageLeaf = Color(0xFF3A8A65);
  static const Color parchmentBg = Color(0xFFFBF8F1);
  static const Color parchmentWarm = Color(0xFFF3EFE4);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color sagePanel = Color(0xFFEEF5F0);
  static const Color sageBorder = Color(0xFFD5E3DA);
  static const Color warmDivider = Color(0xFFE6E0D2);
  static const Color champagneGold = Color(0xFFC59B43);
  static const Color champagneSoft = Color(0xFFF7EFE0);

  // Typography Colors
  static const Color inkDark = Color(0xFF17261E);
  static const Color inkMuted = Color(0xFF4F6257);
  static const Color inkSubtle = Color(0xFF77877D);

  // Sync Status Semantics
  static const Color syncSynced = Color(0xFF1F7A52);
  static const Color syncSyncedBg = Color(0xFFE7F5EE);
  static const Color syncPending = Color(0xFFC98A1B);
  static const Color syncPendingBg = Color(0xFFFDF3E1);
  static const Color syncSyncing = Color(0xFF487A5C);
  static const Color syncSyncingBg = Color(0xFFEAF3ED);
  static const Color syncFailed = Color(0xFFA83232);
  static const Color syncFailedBg = Color(0xFFFBEAEA);

  // Department Donut Chart Botanical Earth Palette (strictly zero blue)
  static const List<Color> chartSlices = [
    Color(0xFF123524), // Heritage Pine
    Color(0xFF267352), // Verdant Sage-Emerald
    Color(0xFFC59B43), // Antique Champagne Gold
    Color(0xFF6B8E4E), // Botanical Moss
    Color(0xFFA45A3D), // Terracotta Clay
    Color(0xFF7D5A4F), // Walnut Bark
    Color(0xFF4D6B53), // Cedar Leaf
    Color(0xFFB3842D), // Harvest Ochre
  ];
}
