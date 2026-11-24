import 'dart:math' as math;
import '../models/chroma_vial_models_057.dart';

class ChromaStageBuilder057 {
  static const int maxStages = 20;

  static const List<String> _stageTitles = [
    'Rosewater Dawn',
    'Velvet Lagoon',
    'Crystal Blossom',
    'Orchid Cascade',
    'Emerald Dewdrop',
    'Amber Silk',
    'Twilight Glass',
    'Royal Apothecary',
    'Starlight Petal',
    'Sapphire Mirage',
    'Coral Fountain',
    'Lavender Mist',
    'Golden Prism',
    'Jade Sanctuary',
    'Amethyst Symphony',
    'Celestial Bloom',
    'Diamond Nectar',
    'Imperial Vial',
    'Chroma Virtuoso',
    'Crown Empress 057',
  ];

  static List<StageConfig057> allStages() {
    return List.generate(maxStages, (i) => buildStage(i + 1));
  }

  static StageConfig057 buildStage(int stageNumber) {
    final stage = stageNumber.clamp(1, maxStages);
    int hueCount;
    String tier;

    if (stage == 1) {
      hueCount = 3;
      tier = 'Starter';
    } else if (stage <= 3) {
      hueCount = 4;
      tier = 'Gentle';
    } else if (stage <= 6) {
      hueCount = 5;
      tier = 'Balanced';
    } else if (stage <= 10) {
      hueCount = 6;
      tier = 'Skilled';
    } else if (stage <= 15) {
      hueCount = 7;
      tier = 'Advanced';
    } else if (stage <= 18) {
      hueCount = 8;
      tier = 'Master';
    } else {
      hueCount = 9;
      tier = 'Grandmaster';
    }

    const int emptyVials = 2;
    final vials = _createSolvableArrangement(
      stage: stage,
      hueCount: hueCount,
      emptyVials: emptyVials,
    );

    return StageConfig057(
      stageNumber: stage,
      stageTitle: _stageTitles[(stage - 1) % _stageTitles.length],
      tierLabel: tier,
      hueCount: hueCount,
      emptyVials: emptyVials,
      targetMoves: hueCount * 3 + stage,
      startingVials: vials,
    );
  }

  static List<CrystalVial057> _createSolvableArrangement({
    required int stage,
    required int hueCount,
    required int emptyVials,
  }) {
    final rng = math.Random(5700 + stage * 131);
    final hues = PotionHue057.values.take(hueCount).toList();

    final columns = List.generate(
      hueCount,
      (i) => List<PotionHue057>.filled(CrystalVial057.maxLayers, hues[i]),
    );

    final swaps = 14 + stage * 5;
    for (int s = 0; s < swaps; s++) {
      final a = rng.nextInt(hueCount);
      final b = (a + 1 + rng.nextInt(hueCount - 1)) % hueCount;
      final r1 = rng.nextInt(CrystalVial057.maxLayers);
      final r2 = rng.nextInt(CrystalVial057.maxLayers);
      final tmp = columns[a][r1];
      columns[a][r1] = columns[b][r2];
      columns[b][r2] = tmp;
    }

    for (int i = 0; i < hueCount; i++) {
      final f = columns[i].first;
      if (columns[i].every((c) => c == f)) {
        final nxt = (i + 1) % hueCount;
        final swap = columns[i][CrystalVial057.maxLayers - 1];
        columns[i][CrystalVial057.maxLayers - 1] = columns[nxt][0];
        columns[nxt][0] = swap;
      }
    }

    final list = <CrystalVial057>[];
    for (int i = 0; i < hueCount; i++) {
      list.add(
        CrystalVial057(
          vialId: i,
          segments: List<PotionHue057>.from(columns[i]),
        ),
      );
    }
    for (int e = 0; e < emptyVials; e++) {
      list.add(
        CrystalVial057(
          vialId: hueCount + e,
          segments: const [],
        ),
      );
    }
    return list;
  }

  static List<int>? suggestOptimalPour(List<CrystalVial057> vials) {
    int bestRank = -999;
    List<int>? bestMove;

    for (int s = 0; s < vials.length; s++) {
      final donor = vials[s];
      if (donor.isEmpty || donor.isCompleteMonochrome) continue;

      for (int t = 0; t < vials.length; t++) {
        if (s == t) continue;
        final receiver = vials[t];
        if (!receiver.canAcceptFrom(donor)) continue;
        if (receiver.isEmpty && donor.isSingleHueOnly) continue;

        final count = donor.transferableUnitsTo(receiver);
        if (count <= 0) continue;

        int rank = 12;
        if (!receiver.isEmpty && receiver.topHue == donor.topHue) {
          rank += 35;
        }
        if (receiver.isSingleHueOnly &&
            (receiver.segments.length + count == CrystalVial057.maxLayers)) {
          rank += 85;
        }
        if (count == donor.topGroupDepth) {
          rank += 24;
        } else {
          rank -= 12;
        }
        if (donor.segments.length == count) {
          rank += 18;
        }

        if (rank > bestRank) {
          bestRank = rank;
          bestMove = [s, t];
        }
      }
    }

    if (bestMove == null) {
      for (int i = 0; i < vials.length; i++) {
        if (vials[i].isEmpty || vials[i].isCompleteMonochrome) continue;
        for (int j = 0; j < vials.length; j++) {
          if (i != j && vials[j].canAcceptFrom(vials[i])) {
            return [i, j];
          }
        }
      }
    }
    return bestMove;
  }
}
