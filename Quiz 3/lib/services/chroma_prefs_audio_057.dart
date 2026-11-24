import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/chroma_vial_models_057.dart';
import 'web_audio_stub_057.dart'
    if (dart.library.html) 'web_audio_html_057.dart';

class ChromaPersistedData057 {
  final int activeStage;
  final int unlockedStage;
  final Set<int> clearedStages;
  final Map<int, int> recordMoves;
  final Map<int, int> stageStars;
  final List<CrystalVial057>? savedVials;
  final int savedMoves;
  final bool musicOn;
  final bool effectsOn;
  final bool hapticsOn;
  final int cumulativePours;

  const ChromaPersistedData057({
    required this.activeStage,
    required this.unlockedStage,
    required this.clearedStages,
    required this.recordMoves,
    required this.stageStars,
    required this.savedVials,
    required this.savedMoves,
    required this.musicOn,
    required this.effectsOn,
    required this.hapticsOn,
    required this.cumulativePours,
  });
}

class ChromaStorageService057 {
  static const String _kActive = 'chroma057_active_stage';
  static const String _kUnlocked = 'chroma057_unlocked_stage';
  static const String _kCleared = 'chroma057_cleared_stages';
  static const String _kRecords = 'chroma057_record_moves';
  static const String _kStars = 'chroma057_stage_stars';
  static const String _kVials = 'chroma057_saved_vials';
  static const String _kMoves = 'chroma057_saved_moves';
  static const String _kMusic = 'chroma057_music';
  static const String _kEffects = 'chroma057_effects';
  static const String _kHaptics = 'chroma057_haptics';
  static const String _kPours = 'chroma057_pours';

  Future<ChromaPersistedData057> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final active = prefs.getInt(_kActive) ?? 1;
      final unlocked = prefs.getInt(_kUnlocked) ?? 3;
      final clearedList = prefs.getStringList(_kCleared) ?? ['1', '2'];
      final cleared = clearedList.map((e) => int.tryParse(e) ?? 1).toSet();

      final records = <int, int>{1: 5, 2: 8};
      final recRaw = prefs.getString(_kRecords);
      if (recRaw != null) {
        final map = jsonDecode(recRaw) as Map<String, dynamic>;
        records.clear();
        map.forEach((k, v) {
          final id = int.tryParse(k);
          if (id != null) records[id] = (v as num).toInt();
        });
      }

      final stars = <int, int>{1: 3, 2: 3};
      final starsRaw = prefs.getString(_kStars);
      if (starsRaw != null) {
        final map = jsonDecode(starsRaw) as Map<String, dynamic>;
        stars.clear();
        map.forEach((k, v) {
          final id = int.tryParse(k);
          if (id != null) stars[id] = (v as num).toInt();
        });
      }

      List<CrystalVial057>? savedVials;
      final vialsRaw = prefs.getString(_kVials);
      if (vialsRaw != null && vialsRaw.isNotEmpty) {
        final decoded = jsonDecode(vialsRaw) as List<dynamic>;
        savedVials = decoded
            .map((e) => CrystalVial057.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      return ChromaPersistedData057(
        activeStage: active,
        unlockedStage: unlocked,
        clearedStages: cleared,
        recordMoves: records,
        stageStars: stars,
        savedVials: savedVials,
        savedMoves: prefs.getInt(_kMoves) ?? 0,
        musicOn: prefs.getBool(_kMusic) ?? true,
        effectsOn: prefs.getBool(_kEffects) ?? true,
        hapticsOn: prefs.getBool(_kHaptics) ?? true,
        cumulativePours: prefs.getInt(_kPours) ?? 14,
      );
    } catch (_) {
      return const ChromaPersistedData057(
        activeStage: 1,
        unlockedStage: 3,
        clearedStages: {1, 2},
        recordMoves: {1: 5, 2: 8},
        stageStars: {1: 3, 2: 3},
        savedVials: null,
        savedMoves: 0,
        musicOn: true,
        effectsOn: true,
        hapticsOn: true,
        cumulativePours: 14,
      );
    }
  }

  Future<void> persist({
    required int activeStage,
    required int unlockedStage,
    required Set<int> clearedStages,
    required Map<int, int> recordMoves,
    required Map<int, int> stageStars,
    required List<CrystalVial057> vials,
    required int moves,
    required bool musicOn,
    required bool effectsOn,
    required bool hapticsOn,
    required int cumulativePours,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kActive, activeStage);
      await prefs.setInt(_kUnlocked, unlockedStage);
      await prefs.setStringList(
        _kCleared,
        clearedStages.map((e) => e.toString()).toList(),
      );
      await prefs.setString(
        _kRecords,
        jsonEncode(recordMoves.map((k, v) => MapEntry(k.toString(), v))),
      );
      await prefs.setString(
        _kStars,
        jsonEncode(stageStars.map((k, v) => MapEntry(k.toString(), v))),
      );
      await prefs.setString(
        _kVials,
        jsonEncode(vials.map((e) => e.toJson()).toList()),
      );
      await prefs.setInt(_kMoves, moves);
      await prefs.setBool(_kMusic, musicOn);
      await prefs.setBool(_kEffects, effectsOn);
      await prefs.setBool(_kHaptics, hapticsOn);
      await prefs.setInt(_kPours, cumulativePours);
    } catch (_) {}
  }
}

class ChromaAudioController057 {
  final PlatformWavPlayer057 _player = PlatformWavPlayer057();
  final Map<String, String> _cache = {};

  bool musicOn = true;
  bool effectsOn = true;
  bool hapticsOn = true;
  bool _bgmActive = false;

  Future<void> setMusic(bool enabled) async {
    musicOn = enabled;
    _bgmActive = enabled;
    if (enabled) {
      final uri = await _dataUri('assets/audio/bgm.wav');
      if (uri != null) {
        _player.playWavDataUri(uri, loop: true, volume: 0.25);
      }
    } else {
      _player.stopBgm();
    }
  }

  Future<void> _ensureBgmOnGesture() async {
    if (musicOn && !_bgmActive) {
      await setMusic(true);
    }
  }

  Future<void> tapButton() async {
    await _ensureBgmOnGesture();
    if (effectsOn) {
      final uri = await _dataUri('assets/audio/click.wav');
      if (uri != null) _player.playWavDataUri(uri, volume: 0.45);
      SystemSound.play(SystemSoundType.click);
    }
    if (hapticsOn) HapticFeedback.selectionClick();
  }

  Future<void> selectBottle() async {
    await _ensureBgmOnGesture();
    if (effectsOn) {
      final uri = await _dataUri('assets/audio/select.wav');
      if (uri != null) _player.playWavDataUri(uri, volume: 0.55);
      SystemSound.play(SystemSoundType.click);
    }
    if (hapticsOn) HapticFeedback.lightImpact();
  }

  Future<void> pourLiquid() async {
    await _ensureBgmOnGesture();
    if (effectsOn) {
      final uri = await _dataUri('assets/audio/pour.wav');
      if (uri != null) _player.playWavDataUri(uri, volume: 0.72);
      SystemSound.play(SystemSoundType.click);
    }
    if (hapticsOn) HapticFeedback.mediumImpact();
  }

  Future<void> rejectInvalid() async {
    await _ensureBgmOnGesture();
    if (effectsOn) {
      final uri = await _dataUri('assets/audio/invalid.wav');
      if (uri != null) _player.playWavDataUri(uri, volume: 0.65);
      SystemSound.play(SystemSoundType.alert);
    }
    if (hapticsOn) HapticFeedback.heavyImpact();
  }

  Future<void> celebrateVictory() async {
    if (effectsOn) {
      final uri = await _dataUri('assets/audio/victory.wav');
      if (uri != null) _player.playWavDataUri(uri, volume: 0.8);
      SystemSound.play(SystemSoundType.click);
    }
    if (hapticsOn) HapticFeedback.heavyImpact();
  }

  Future<String?> _dataUri(String path) async {
    if (_cache.containsKey(path)) return _cache[path];
    try {
      final data = await rootBundle.load(path);
      final b64 = base64Encode(data.buffer.asUint8List());
      final uri = 'data:audio/wav;base64,$b64';
      _cache[path] = uri;
      return uri;
    } catch (_) {
      return null;
    }
  }
}
