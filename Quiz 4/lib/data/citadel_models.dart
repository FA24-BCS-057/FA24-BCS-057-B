import 'dart:ui';

enum BrickKind {
  marbleBlock,
  armoredPillar,
  prismRow,
  prismColumn,
  rubyDetonator,
  jadeOrb,
}

enum ArenaPhase {
  aiming,
  volley,
  stageCleared,
  citadelFallen,
}

enum TacticalRelic {
  solarDoubleStrike,
  volleySurge,
  earthTremor,
}

class CitadelBrick {
  CitadelBrick({
    required this.id,
    required this.col,
    required this.row,
    required this.hp,
    required this.maxHp,
    this.kind = BrickKind.marbleBlock,
    this.hitFlash = 0.0,
    this.dropOffset = 0.0,
  });

  final int id;
  int col;
  int row;
  int hp;
  final int maxHp;
  final BrickKind kind;
  double hitFlash;
  double dropOffset;

  bool get isPickup => kind == BrickKind.jadeOrb;
  bool get isSpecialPower =>
      kind == BrickKind.prismRow ||
      kind == BrickKind.prismColumn ||
      kind == BrickKind.rubyDetonator;

  CitadelBrick copy() => CitadelBrick(
        id: id,
        col: col,
        row: row,
        hp: hp,
        maxHp: maxHp,
        kind: kind,
        hitFlash: hitFlash,
        dropOffset: dropOffset,
      );
}

class CitadelSphere {
  CitadelSphere({
    required this.id,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    this.returning = false,
    this.returned = false,
    List<Offset>? trail,
  }) : trail = trail ?? <Offset>[];

  final int id;
  double x;
  double y;
  double vx;
  double vy;
  bool returning;
  bool returned;
  final List<Offset> trail;
}

class GemShardParticle {
  GemShardParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.angle,
    required this.vAngle,
    required this.color,
    required this.life,
    required this.maxLife,
    this.isRing = false,
  });

  double x;
  double y;
  double vx;
  double vy;
  double size;
  double angle;
  double vAngle;
  final Color color;
  double life;
  final double maxLife;
  final bool isRing;

  double get progress => (1.0 - (life / maxLife)).clamp(0.0, 1.0);
}

class PrismBeamFx {
  PrismBeamFx({
    required this.isRow,
    required this.index,
    required this.color,
    required this.life,
    required this.maxLife,
  });

  final bool isRow;
  final int index;
  final Color color;
  double life;
  final double maxLife;

  double get opacity => (life / maxLife).clamp(0.0, 1.0);
}

class FloatingCallout {
  FloatingCallout({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
    required this.life,
    required this.maxLife,
  });

  double x;
  double y;
  final String text;
  final Color color;
  double life;
  final double maxLife;

  double get opacity => (life / maxLife).clamp(0.0, 1.0);
}

class StageCellSpec {
  const StageCellSpec({
    required this.col,
    required this.row,
    required this.hp,
    this.kind = BrickKind.marbleBlock,
  });

  final int col;
  final int row;
  final int hp;
  final BrickKind kind;
}

class StageBlueprint {
  const StageBlueprint({
    required this.stageNumber,
    required this.title,
    required this.subtitle,
    required this.motif,
    required this.startingBalls,
    required this.starThresholds,
    required this.cells,
  });

  final int stageNumber;
  final String title;
  final String subtitle;
  final String motif;
  final int startingBalls;
  final List<int> starThresholds; // [1-star, 2-star, 3-star]
  final List<StageCellSpec> cells;
}

class CitadelTrophy {
  const CitadelTrophy({
    required this.id,
    required this.title,
    required this.description,
    required this.badgeLabel,
    required this.accentValue,
    required this.targetCount,
  });

  final String id;
  final String title;
  final String description;
  final String badgeLabel;
  final int accentValue;
  final int targetCount;
}

class CitadelSaveData {
  const CitadelSaveData({
    this.unlockedStage = 1,
    this.stageStars = const <int, int>{},
    this.stageBestScores = const <int, int>{},
    this.highScore = 0,
    this.endlessBestScore = 0,
    this.endlessBestWave = 0,
    this.careerBricksShattered = 0,
    this.careerHighestCombo = 0,
    this.careerGamesPlayed = 0,
    this.careerRelicsUsed = 0,
    this.unlockedTrophyIds = const <String>{},
    this.musicEnabled = true,
    this.sfxEnabled = true,
    this.hapticsEnabled = true,
    this.aimReflectionEnabled = true,
  });

  final int unlockedStage;
  final Map<int, int> stageStars;
  final Map<int, int> stageBestScores;
  final int highScore;
  final int endlessBestScore;
  final int endlessBestWave;
  final int careerBricksShattered;
  final int careerHighestCombo;
  final int careerGamesPlayed;
  final int careerRelicsUsed;
  final Set<String> unlockedTrophyIds;
  final bool musicEnabled;
  final bool sfxEnabled;
  final bool hapticsEnabled;
  final bool aimReflectionEnabled;

  int get totalStars =>
      stageStars.values.fold<int>(0, (sum, stars) => sum + stars);

  CitadelSaveData copyWith({
    int? unlockedStage,
    Map<int, int>? stageStars,
    Map<int, int>? stageBestScores,
    int? highScore,
    int? endlessBestScore,
    int? endlessBestWave,
    int? careerBricksShattered,
    int? careerHighestCombo,
    int? careerGamesPlayed,
    int? careerRelicsUsed,
    Set<String>? unlockedTrophyIds,
    bool? musicEnabled,
    bool? sfxEnabled,
    bool? hapticsEnabled,
    bool? aimReflectionEnabled,
  }) {
    return CitadelSaveData(
      unlockedStage: unlockedStage ?? this.unlockedStage,
      stageStars: stageStars ?? this.stageStars,
      stageBestScores: stageBestScores ?? this.stageBestScores,
      highScore: highScore ?? this.highScore,
      endlessBestScore: endlessBestScore ?? this.endlessBestScore,
      endlessBestWave: endlessBestWave ?? this.endlessBestWave,
      careerBricksShattered:
          careerBricksShattered ?? this.careerBricksShattered,
      careerHighestCombo: careerHighestCombo ?? this.careerHighestCombo,
      careerGamesPlayed: careerGamesPlayed ?? this.careerGamesPlayed,
      careerRelicsUsed: careerRelicsUsed ?? this.careerRelicsUsed,
      unlockedTrophyIds: unlockedTrophyIds ?? this.unlockedTrophyIds,
      musicEnabled: musicEnabled ?? this.musicEnabled,
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      aimReflectionEnabled: aimReflectionEnabled ?? this.aimReflectionEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'unlockedStage': unlockedStage,
      'stageStars': stageStars.map((k, v) => MapEntry('$k', v)),
      'stageBestScores': stageBestScores.map((k, v) => MapEntry('$k', v)),
      'highScore': highScore,
      'endlessBestScore': endlessBestScore,
      'endlessBestWave': endlessBestWave,
      'careerBricksShattered': careerBricksShattered,
      'careerHighestCombo': careerHighestCombo,
      'careerGamesPlayed': careerGamesPlayed,
      'careerRelicsUsed': careerRelicsUsed,
      'unlockedTrophyIds': unlockedTrophyIds.toList(),
      'musicEnabled': musicEnabled,
      'sfxEnabled': sfxEnabled,
      'hapticsEnabled': hapticsEnabled,
      'aimReflectionEnabled': aimReflectionEnabled,
    };
  }

  factory CitadelSaveData.fromJson(Map<String, dynamic> json) {
    final rawStars = (json['stageStars'] as Map?) ?? const {};
    final rawScores = (json['stageBestScores'] as Map?) ?? const {};
    final rawTrophies = (json['unlockedTrophyIds'] as List?) ?? const [];

    return CitadelSaveData(
      unlockedStage: (json['unlockedStage'] as num?)?.toInt() ?? 1,
      stageStars: {
        for (final entry in rawStars.entries)
          int.parse(entry.key.toString()): (entry.value as num).toInt(),
      },
      stageBestScores: {
        for (final entry in rawScores.entries)
          int.parse(entry.key.toString()): (entry.value as num).toInt(),
      },
      highScore: (json['highScore'] as num?)?.toInt() ?? 0,
      endlessBestScore: (json['endlessBestScore'] as num?)?.toInt() ?? 0,
      endlessBestWave: (json['endlessBestWave'] as num?)?.toInt() ?? 0,
      careerBricksShattered:
          (json['careerBricksShattered'] as num?)?.toInt() ?? 0,
      careerHighestCombo: (json['careerHighestCombo'] as num?)?.toInt() ?? 0,
      careerGamesPlayed: (json['careerGamesPlayed'] as num?)?.toInt() ?? 0,
      careerRelicsUsed: (json['careerRelicsUsed'] as num?)?.toInt() ?? 0,
      unlockedTrophyIds: rawTrophies.map((e) => e.toString()).toSet(),
      musicEnabled: json['musicEnabled'] as bool? ?? true,
      sfxEnabled: json['sfxEnabled'] as bool? ?? true,
      hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
      aimReflectionEnabled: json['aimReflectionEnabled'] as bool? ?? true,
    );
  }
}
