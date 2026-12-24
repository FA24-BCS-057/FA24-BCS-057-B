import 'dart:math' as math;

import 'citadel_models.dart';

/// 12 Handcrafted Architectural Chapters + Endless Citadel Wave Generator.
class CitadelStages {
  CitadelStages._();

  static const int totalCampaignStages = 12;
  static const int boardColumns = 7;

  static List<StageBlueprint> get allStages => _stages;

  static StageBlueprint byNumber(int stageNumber) {
    final idx = (stageNumber - 1).clamp(0, _stages.length - 1);
    return _stages[idx];
  }

  /// Generates an escalating row at [row] = 0 for Endless Citadel mode.
  static List<StageCellSpec> generateEndlessRow({
    required int wave,
    required math.Random rng,
  }) {
    final specs = <StageCellSpec>[];
    final baseHp = (wave * 2 + 2).clamp(2, 180);
    final orbCol = rng.nextInt(boardColumns);

    // Guarantee at least one +1 Jade Orb every wave for satisfying growth
    specs.add(StageCellSpec(
      col: orbCol,
      row: 0,
      hp: 1,
      kind: BrickKind.jadeOrb,
    ));

    // Decide special brick slot on wave >= 2
    int? specialCol;
    BrickKind specialKind = BrickKind.prismRow;
    if (wave >= 2 && rng.nextDouble() < 0.55) {
      final candidates = [
        for (int c = 0; c < boardColumns; c++)
          if (c != orbCol) c,
      ];
      specialCol = candidates[rng.nextInt(candidates.length)];
      final roll = rng.nextInt(3);
      specialKind = roll == 0
          ? BrickKind.prismRow
          : (roll == 1 ? BrickKind.prismColumn : BrickKind.rubyDetonator);
    }

    int placedBlocks = 0;
    for (int col = 0; col < boardColumns; col++) {
      if (col == orbCol) continue;
      if (col == specialCol) {
        specs.add(StageCellSpec(
          col: col,
          row: 0,
          hp: math.max(2, (baseHp * 0.75).round()),
          kind: specialKind,
        ));
        placedBlocks++;
        continue;
      }

      final fillChance = (0.56 + (wave * 0.02)).clamp(0.56, 0.84);
      if (rng.nextDouble() < fillChance) {
        final isArmored = wave >= 4 && rng.nextDouble() < 0.22;
        final hp = isArmored
            ? (baseHp * 1.45).round()
            : math.max(1, baseHp + rng.nextInt(math.max(2, wave ~/ 2 + 2)));
        specs.add(StageCellSpec(
          col: col,
          row: 0,
          hp: hp,
          kind: isArmored ? BrickKind.armoredPillar : BrickKind.marbleBlock,
        ));
        placedBlocks++;
      }
    }

    // Ensure at least 3 solid bricks per wave
    if (placedBlocks < 3) {
      for (int col = 0; col < boardColumns && placedBlocks < 3; col++) {
        if (specs.any((s) => s.col == col)) continue;
        specs.add(StageCellSpec(
          col: col,
          row: 0,
          hp: baseHp,
          kind: BrickKind.marbleBlock,
        ));
        placedBlocks++;
      }
    }

    return specs;
  }

  /// Helper to parse an ASCII blueprint into StageCellSpecs cleanly.
  /// Legend:
  /// '.' = empty
  /// '1'..'9' = marble block with multiplier * baseHp
  /// 'A' = armored pillar (2x baseHp)
  /// 'H' = horizontal prism row beam
  /// 'V' = vertical prism column beam
  /// 'R' = ruby 3x3 detonator
  /// 'J' = +1 Jade Sphere pickup
  static List<StageCellSpec> _parsePattern(List<String> rows, int baseHp) {
    final list = <StageCellSpec>[];
    for (int r = 0; r < rows.length; r++) {
      final line = rows[r];
      for (int c = 0; c < line.length && c < boardColumns; c++) {
        final ch = line[c];
        if (ch == '.' || ch == ' ') continue;
        switch (ch) {
          case 'J':
            list.add(StageCellSpec(
                col: c, row: r, hp: 1, kind: BrickKind.jadeOrb));
          case 'H':
            list.add(StageCellSpec(
                col: c, row: r, hp: math.max(2, baseHp), kind: BrickKind.prismRow));
          case 'V':
            list.add(StageCellSpec(
                col: c,
                row: r,
                hp: math.max(2, baseHp),
                kind: BrickKind.prismColumn));
          case 'R':
            list.add(StageCellSpec(
                col: c,
                row: r,
                hp: math.max(2, (baseHp * 1.1).round()),
                kind: BrickKind.rubyDetonator));
          case 'A':
            list.add(StageCellSpec(
                col: c,
                row: r,
                hp: math.max(4, baseHp * 2),
                kind: BrickKind.armoredPillar));
          default:
            final mult = int.tryParse(ch) ?? 1;
            list.add(StageCellSpec(
              col: c,
              row: r,
              hp: math.max(1, baseHp * mult),
              kind: BrickKind.marbleBlock,
            ));
        }
      }
    }
    return list;
  }

  static final List<StageBlueprint> _stages = [
    StageBlueprint(
      stageNumber: 1,
      title: 'Alabaster Gate',
      subtitle: 'Grand Entrance Arch',
      motif: 'Grand Arch',
      startingBalls: 5,
      starThresholds: [600, 1200, 1800],
      cells: _parsePattern([
        '.12221.',
        '12.J.21',
        '1.H.R.1',
        '1.....1',
      ], 2),
    ),
    StageBlueprint(
      stageNumber: 2,
      title: 'Sunburst Pyramid',
      subtitle: 'Stepped Topaz Ziggurat',
      motif: 'Topaz Ziggurat',
      startingBalls: 6,
      starThresholds: [900, 1700, 2500],
      cells: _parsePattern([
        '...3...',
        '..2R2..',
        '.12J21.',
        '11H1H11',
      ], 3),
    ),
    StageBlueprint(
      stageNumber: 3,
      title: 'Emerald Courtyard',
      subtitle: 'Botanical Pavilion',
      motif: 'Garden Cloister',
      startingBalls: 7,
      starThresholds: [1200, 2200, 3200],
      cells: _parsePattern([
        '22.V.22',
        '2J.2.J2',
        '.12R21.',
        '2..1..2',
      ], 3),
    ),
    StageBlueprint(
      stageNumber: 4,
      title: 'Crown Diamond',
      subtitle: 'Faceted Royal Lozenge',
      motif: 'Jewel Lozenge',
      startingBalls: 8,
      starThresholds: [1500, 2700, 3900],
      cells: _parsePattern([
        '...A...',
        '..2R2..',
        '.2J3J2.',
        '..2H2..',
        '...1...',
      ], 4),
    ),
    StageBlueprint(
      stageNumber: 5,
      title: 'Twin Bastions',
      subtitle: 'Dual Fortress Towers',
      motif: 'Twin Towers',
      startingBalls: 9,
      starThresholds: [1900, 3400, 4800],
      cells: _parsePattern([
        'A2...2A',
        '2V.J.V2',
        '22.R.22',
        '1H...H1',
      ], 4),
    ),
    StageBlueprint(
      stageNumber: 6,
      title: 'Mosaic Lattice',
      subtitle: 'Interlocking Tile Cloister',
      motif: 'Checker Mosaic',
      startingBalls: 10,
      starThresholds: [2300, 4000, 5600],
      cells: _parsePattern([
        '2.3.3.2',
        '.R.J.R.',
        '2.H.H.2',
        '.1.V.1.',
        '1.2.2.1',
      ], 5),
    ),
    StageBlueprint(
      stageNumber: 7,
      title: 'Amethyst Spire',
      subtitle: 'Crystal Cathedral Nave',
      motif: 'Crystal Spire',
      startingBalls: 11,
      starThresholds: [2800, 4800, 6600],
      cells: _parsePattern([
        '..A3A..',
        '.2VRV2.',
        '2.J.J.2',
        '.22H22.',
        '..1.1..',
      ], 5),
    ),
    StageBlueprint(
      stageNumber: 8,
      title: 'Jade Colonnade',
      subtitle: 'Pillared Prism Gallery',
      motif: 'Colonnade',
      startingBalls: 12,
      starThresholds: [3300, 5600, 7800],
      cells: _parsePattern([
        'A.A.A.A',
        '2J2R2J2',
        '2.V.V.2',
        'H.2.2.H',
        '1..1..1',
      ], 6),
    ),
    StageBlueprint(
      stageNumber: 9,
      title: 'Ruby Sanctum',
      subtitle: 'Explosive Treasury Vault',
      motif: 'Ruby Chamber',
      startingBalls: 13,
      starThresholds: [3900, 6500, 9000],
      cells: _parsePattern([
        '3A3A3A3',
        '2R.J.R2',
        '2.3R3.2',
        '.H.V.H.',
        '1.2.2.1',
      ], 6),
    ),
    StageBlueprint(
      stageNumber: 10,
      title: 'Gilded Rotunda',
      subtitle: 'Concentric Brass Dome',
      motif: 'Grand Rotunda',
      startingBalls: 14,
      starThresholds: [4500, 7500, 10400],
      cells: _parsePattern([
        '.2AAA2.',
        '2J.R.J2',
        '3V.A.V3',
        '2.H.H.2',
        '.12.21.',
      ], 7),
    ),
    StageBlueprint(
      stageNumber: 11,
      title: 'Obsidian Vault',
      subtitle: 'Armored Stone Keep',
      motif: 'Armored Keep',
      startingBalls: 15,
      starThresholds: [5200, 8600, 12000],
      cells: _parsePattern([
        'AA3R3AA',
        '3.J.J.3',
        'A2VAV2A',
        '2.H.H.2',
        '.2R.R2.',
      ], 8),
    ),
    StageBlueprint(
      stageNumber: 12,
      title: 'Royal Citadel',
      subtitle: 'The Grand Crown Finale',
      motif: 'Crown Citadel',
      startingBalls: 16,
      starThresholds: [6200, 10200, 14500],
      cells: _parsePattern([
        'A.A.A.A',
        '3AR3RA3',
        '2J3V3J2',
        '2H.R.H2',
        '.23.32.',
        '..1.1..',
      ], 9),
    ),
  ];
}
