import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/citadel_audio_engine.dart';
import 'citadel_models.dart';
import 'citadel_stages.dart';

class CitadelTrophiesCatalog {
  CitadelTrophiesCatalog._();

  static const List<CitadelTrophy> all = [
    CitadelTrophy(
      id: 'first_fracture',
      title: 'First Fracture',
      description: 'Shatter 25 architectural gemstone tiles across any mode.',
      badgeLabel: '25 GEMS',
      accentValue: 0xFF2E8B6E,
      targetCount: 25,
    ),
    CitadelTrophy(
      id: 'combo_artisan',
      title: 'Combo Artisan',
      description: 'Chain a 12× impact streak in a single sphere volley.',
      badgeLabel: '12× STREAK',
      accentValue: 0xFFE5A93B,
      targetCount: 12,
    ),
    CitadelTrophy(
      id: 'prism_architect',
      title: 'Prism Architect',
      description: 'Earn 9 or more golden stars in the Campaign Chapters.',
      badgeLabel: '9 STARS',
      accentValue: 0xFF0E4D4E,
      targetCount: 9,
    ),
    CitadelTrophy(
      id: 'relic_tactician',
      title: 'Relic Tactician',
      description: 'Activate 3 tactical HUD relics during gameplay.',
      badgeLabel: '3 RELICS',
      accentValue: 0xFF7C5CBF,
      targetCount: 3,
    ),
    CitadelTrophy(
      id: 'endless_sentinel',
      title: 'Endless Sentinel',
      description: 'Survive through Wave 5 in Endless Citadel mode.',
      badgeLabel: 'WAVE 5',
      accentValue: 0xFFE05263,
      targetCount: 5,
    ),
    CitadelTrophy(
      id: 'citadel_sovereign',
      title: 'Citadel Sovereign',
      description: 'Achieve a single-run High Score of 5,000 points or higher.',
      badgeLabel: '5,000 PTS',
      accentValue: 0xFFC89632,
      targetCount: 5000,
    ),
    CitadelTrophy(
      id: 'master_mason',
      title: 'Master Mason',
      description: 'Shatter 200 total gemstone tiles in your career.',
      badgeLabel: '200 GEMS',
      accentValue: 0xFF3A7CA5,
      targetCount: 200,
    ),
    CitadelTrophy(
      id: 'grand_crowned',
      title: 'Grand Crowned',
      description: 'Unlock all 12 Campaign Chapters of the Royal Citadel.',
      badgeLabel: '12 STAGES',
      accentValue: 0xFF0E4D4E,
      targetCount: 12,
    ),
  ];

  static Set<String> evaluateUnlocked(CitadelSaveData data) {
    final unlocked = Set<String>.from(data.unlockedTrophyIds);
    if (data.careerBricksShattered >= 25) unlocked.add('first_fracture');
    if (data.careerHighestCombo >= 12) unlocked.add('combo_artisan');
    if (data.totalStars >= 9) unlocked.add('prism_architect');
    if (data.careerRelicsUsed >= 3) unlocked.add('relic_tactician');
    if (data.endlessBestWave >= 5) unlocked.add('endless_sentinel');
    if (data.highScore >= 5000) unlocked.add('citadel_sovereign');
    if (data.careerBricksShattered >= 200) unlocked.add('master_mason');
    if (data.unlockedStage >= CitadelStages.totalCampaignStages) {
      unlocked.add('grand_crowned');
    }
    return unlocked;
  }

  static int progressFor(String trophyId, CitadelSaveData data) {
    return switch (trophyId) {
      'first_fracture' => data.careerBricksShattered,
      'combo_artisan' => data.careerHighestCombo,
      'prism_architect' => data.totalStars,
      'relic_tactician' => data.careerRelicsUsed,
      'endless_sentinel' => data.endlessBestWave,
      'citadel_sovereign' => data.highScore,
      'master_mason' => data.careerBricksShattered,
      'grand_crowned' => data.unlockedStage,
      _ => 0,
    };
  }
}

class CitadelPersistence {
  CitadelPersistence({SharedPreferences? prefs}) : _prefsOverride = prefs;

  static const String storageKey = 'prism_citadel_057_profile_v1';
  final SharedPreferences? _prefsOverride;

  Future<SharedPreferences> _getPrefs() async {
    return _prefsOverride ?? await SharedPreferences.getInstance();
  }

  Future<CitadelSaveData> load() async {
    try {
      final prefs = await _getPrefs();
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) {
        return const CitadelSaveData();
      }
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return CitadelSaveData.fromJson(map);
    } catch (_) {
      return const CitadelSaveData();
    }
  }

  Future<void> save(CitadelSaveData data) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(storageKey, jsonEncode(data.toJson()));
    } catch (_) {
      // Safe fallback if storage is unavailable
    }
  }

  Future<void> clear() async {
    try {
      final prefs = await _getPrefs();
      await prefs.remove(storageKey);
    } catch (_) {
      // Safe fallback
    }
  }
}

class CitadelProfileNotifier extends StateNotifier<CitadelSaveData> {
  CitadelProfileNotifier(this._persistence) : super(const CitadelSaveData());

  final CitadelPersistence _persistence;
  bool _loaded = false;

  bool get isLoaded => _loaded;

  Future<void> hydrate() async {
    final loaded = await _persistence.load();
    final withTrophies = loaded.copyWith(
      unlockedTrophyIds: CitadelTrophiesCatalog.evaluateUnlocked(loaded),
    );
    state = withTrophies;
    _loaded = true;
    CitadelAudioEngine.instance.configure(
      sfx: state.sfxEnabled,
      music: state.musicEnabled,
      haptics: state.hapticsEnabled,
    );
  }

  Future<void> _commit(CitadelSaveData next) async {
    final evaluated = next.copyWith(
      unlockedTrophyIds: CitadelTrophiesCatalog.evaluateUnlocked(next),
    );
    state = evaluated;
    CitadelAudioEngine.instance.configure(
      sfx: state.sfxEnabled,
      music: state.musicEnabled,
      haptics: state.hapticsEnabled,
    );
    await _persistence.save(evaluated);
  }

  Future<void> recordCampaignClear({
    required int stageNumber,
    required int score,
    required int stars,
    required int bricksShattered,
    required int maxCombo,
    required int relicsUsed,
  }) async {
    final nextStars = Map<int, int>.from(state.stageStars);
    nextStars[stageNumber] = math.max(nextStars[stageNumber] ?? 0, stars);

    final nextBestScores = Map<int, int>.from(state.stageBestScores);
    nextBestScores[stageNumber] =
        math.max(nextBestScores[stageNumber] ?? 0, score);

    final nextUnlocked = math.min(
      CitadelStages.totalCampaignStages,
      math.max(state.unlockedStage, stageNumber + 1),
    );

    await _commit(
      state.copyWith(
        unlockedStage: nextUnlocked,
        stageStars: nextStars,
        stageBestScores: nextBestScores,
        highScore: math.max(state.highScore, score),
        careerBricksShattered: state.careerBricksShattered + bricksShattered,
        careerHighestCombo: math.max(state.careerHighestCombo, maxCombo),
        careerGamesPlayed: state.careerGamesPlayed + 1,
        careerRelicsUsed: state.careerRelicsUsed + relicsUsed,
      ),
    );
  }

  Future<void> recordRunSummary({
    required bool isEndless,
    required int score,
    required int waveReached,
    required int bricksShattered,
    required int maxCombo,
    required int relicsUsed,
  }) async {
    await _commit(
      state.copyWith(
        highScore: math.max(state.highScore, score),
        endlessBestScore: isEndless
            ? math.max(state.endlessBestScore, score)
            : state.endlessBestScore,
        endlessBestWave: isEndless
            ? math.max(state.endlessBestWave, waveReached)
            : state.endlessBestWave,
        careerBricksShattered: state.careerBricksShattered + bricksShattered,
        careerHighestCombo: math.max(state.careerHighestCombo, maxCombo),
        careerGamesPlayed: state.careerGamesPlayed + 1,
        careerRelicsUsed: state.careerRelicsUsed + relicsUsed,
      ),
    );
  }

  Future<void> toggleMusic(bool value) async {
    await _commit(state.copyWith(musicEnabled: value));
  }

  Future<void> toggleSfx(bool value) async {
    await _commit(state.copyWith(sfxEnabled: value));
  }

  Future<void> toggleHaptics(bool value) async {
    await _commit(state.copyWith(hapticsEnabled: value));
  }

  Future<void> toggleAimReflection(bool value) async {
    await _commit(state.copyWith(aimReflectionEnabled: value));
  }

  Future<void> resetAllProgress() async {
    await _persistence.clear();
    final fresh = CitadelSaveData(
      musicEnabled: state.musicEnabled,
      sfxEnabled: state.sfxEnabled,
      hapticsEnabled: state.hapticsEnabled,
      aimReflectionEnabled: state.aimReflectionEnabled,
    );
    await _commit(fresh);
  }

  /// Directly replace state (useful for testing & seeded previews).
  void replaceState(CitadelSaveData data) {
    state = data.copyWith(
      unlockedTrophyIds: CitadelTrophiesCatalog.evaluateUnlocked(data),
    );
  }
}

final citadelPersistenceProvider = Provider<CitadelPersistence>((ref) {
  return CitadelPersistence();
});

final citadelProfileProvider =
    StateNotifierProvider<CitadelProfileNotifier, CitadelSaveData>((ref) {
  final persistence = ref.watch(citadelPersistenceProvider);
  return CitadelProfileNotifier(persistence);
});
