import 'package:flutter/material.dart';

enum PotionHue057 {
  crimsonRose,
  oceanAzure,
  mintJade,
  amberGold,
  lavenderViolet,
  coralSunset,
  orchidPink,
  turquoiseSky,
  pistachioLeaf,
}

extension PotionHue057X on PotionHue057 {
  String get displayName {
    switch (this) {
      case PotionHue057.crimsonRose:
        return 'Crimson Rose';
      case PotionHue057.oceanAzure:
        return 'Ocean Azure';
      case PotionHue057.mintJade:
        return 'Mint Jade';
      case PotionHue057.amberGold:
        return 'Amber Gold';
      case PotionHue057.lavenderViolet:
        return 'Lavender Violet';
      case PotionHue057.coralSunset:
        return 'Coral Sunset';
      case PotionHue057.orchidPink:
        return 'Orchid Pink';
      case PotionHue057.turquoiseSky:
        return 'Turquoise Sky';
      case PotionHue057.pistachioLeaf:
        return 'Pistachio Leaf';
    }
  }

  Color get baseColor {
    switch (this) {
      case PotionHue057.crimsonRose:
        return const Color(0xFFF43F5E);
      case PotionHue057.oceanAzure:
        return const Color(0xFF3B82F6);
      case PotionHue057.mintJade:
        return const Color(0xFF10B981);
      case PotionHue057.amberGold:
        return const Color(0xFFF59E0B);
      case PotionHue057.lavenderViolet:
        return const Color(0xFF8B5CF6);
      case PotionHue057.coralSunset:
        return const Color(0xFFF97316);
      case PotionHue057.orchidPink:
        return const Color(0xFFEC4899);
      case PotionHue057.turquoiseSky:
        return const Color(0xFF06B6D4);
      case PotionHue057.pistachioLeaf:
        return const Color(0xFF84CC16);
    }
  }

  Color get shimmerColor {
    switch (this) {
      case PotionHue057.crimsonRose:
        return const Color(0xFFFDA4AF);
      case PotionHue057.oceanAzure:
        return const Color(0xFF93C5FD);
      case PotionHue057.mintJade:
        return const Color(0xFF6EE7B7);
      case PotionHue057.amberGold:
        return const Color(0xFFFDE68A);
      case PotionHue057.lavenderViolet:
        return const Color(0xFFC4B5FD);
      case PotionHue057.coralSunset:
        return const Color(0xFFFDBA74);
      case PotionHue057.orchidPink:
        return const Color(0xFFF9A8D4);
      case PotionHue057.turquoiseSky:
        return const Color(0xFF67E8F9);
      case PotionHue057.pistachioLeaf:
        return const Color(0xFFBEF264);
    }
  }

  Color get shadowColor {
    switch (this) {
      case PotionHue057.crimsonRose:
        return const Color(0xFFBE123C);
      case PotionHue057.oceanAzure:
        return const Color(0xFF1D4ED8);
      case PotionHue057.mintJade:
        return const Color(0xFF047857);
      case PotionHue057.amberGold:
        return const Color(0xFFB45309);
      case PotionHue057.lavenderViolet:
        return const Color(0xFF5B21B6);
      case PotionHue057.coralSunset:
        return const Color(0xFFC2410C);
      case PotionHue057.orchidPink:
        return const Color(0xFF9D174D);
      case PotionHue057.turquoiseSky:
        return const Color(0xFF0E7490);
      case PotionHue057.pistachioLeaf:
        return const Color(0xFF3F6212);
    }
  }
}

class CrystalVial057 {
  static const int maxLayers = 4;

  final int vialId;
  final List<PotionHue057> segments;
  final int capacity;

  const CrystalVial057({
    required this.vialId,
    required this.segments,
    this.capacity = maxLayers,
  });

  bool get isEmpty => segments.isEmpty;
  bool get isFull => segments.length >= capacity;
  int get freeSlots => capacity - segments.length;

  PotionHue057? get topHue => segments.isEmpty ? null : segments.last;

  int get topGroupDepth {
    if (segments.isEmpty) return 0;
    final top = segments.last;
    int depth = 0;
    for (int i = segments.length - 1; i >= 0; i--) {
      if (segments[i] == top) {
        depth++;
      } else {
        break;
      }
    }
    return depth;
  }

  bool get isCompleteMonochrome {
    if (segments.length != capacity) return false;
    final first = segments.first;
    return segments.every((h) => h == first);
  }

  bool get isSingleHueOnly {
    if (segments.isEmpty) return true;
    final first = segments.first;
    return segments.every((h) => h == first);
  }

  bool canAcceptFrom(CrystalVial057 donor) {
    if (vialId == donor.vialId) return false;
    if (donor.isEmpty) return false;
    if (isFull) return false;
    if (isEmpty) return true;
    return topHue == donor.topHue;
  }

  int transferableUnitsTo(CrystalVial057 receiver) {
    if (!receiver.canAcceptFrom(this)) return 0;
    final depth = topGroupDepth;
    final space = receiver.freeSlots;
    return depth < space ? depth : space;
  }

  CrystalVial057 cloneWith({List<PotionHue057>? segments}) {
    return CrystalVial057(
      vialId: vialId,
      segments: segments ?? List<PotionHue057>.from(this.segments),
      capacity: capacity,
    );
  }

  Map<String, dynamic> toJson() => {
        'vialId': vialId,
        'segments': segments.map((e) => e.index).toList(),
      };

  factory CrystalVial057.fromJson(Map<String, dynamic> map) {
    final list = (map['segments'] as List<dynamic>? ?? [])
        .map((e) => PotionHue057.values[(e as num).toInt()])
        .toList();
    return CrystalVial057(
      vialId: (map['vialId'] as num?)?.toInt() ?? 0,
      segments: list,
    );
  }
}

class PourStep057 {
  final int sourceIndex;
  final int targetIndex;
  final PotionHue057 hue;
  final int units;

  const PourStep057({
    required this.sourceIndex,
    required this.targetIndex,
    required this.hue,
    required this.units,
  });
}

class StageConfig057 {
  final int stageNumber;
  final String stageTitle;
  final String tierLabel;
  final int hueCount;
  final int emptyVials;
  final int targetMoves;
  final List<CrystalVial057> startingVials;

  const StageConfig057({
    required this.stageNumber,
    required this.stageTitle,
    required this.tierLabel,
    required this.hueCount,
    required this.emptyVials,
    required this.targetMoves,
    required this.startingVials,
  });
}

class MilestoneMedal057 {
  final String code;
  final String title;
  final String detail;
  final IconData icon;
  final Color color;
  final bool earned;
  final String statusText;

  const MilestoneMedal057({
    required this.code,
    required this.title,
    required this.detail,
    required this.icon,
    required this.color,
    required this.earned,
    required this.statusText,
  });
}
