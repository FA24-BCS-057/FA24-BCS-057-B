import 'package:flutter/services.dart';

enum CitadelSfx {
  shoot,
  bounce,
  breakGem,
  powerup,
  victory,
  gameover,
}

/// Bridges Flutter audio cues to native Android SoundPool + MediaPlayer via
/// MethodChannel('prism_citadel_057/audio') with graceful test/desktop fallback.
class CitadelAudioEngine {
  CitadelAudioEngine._();
  static final CitadelAudioEngine instance = CitadelAudioEngine._();

  static const MethodChannel _channel =
      MethodChannel('prism_citadel_057/audio');

  bool sfxEnabled = true;
  bool musicEnabled = true;
  bool hapticsEnabled = true;

  DateTime _lastBounceTime = DateTime.fromMillisecondsSinceEpoch(0);

  void configure({
    required bool sfx,
    required bool music,
    required bool haptics,
  }) {
    final prevMusic = musicEnabled;
    sfxEnabled = sfx;
    musicEnabled = music;
    hapticsEnabled = haptics;

    if (!musicEnabled && prevMusic) {
      stopBgm();
    } else if (musicEnabled && !prevMusic) {
      startBgm();
    }
  }

  Future<void> playSfx(CitadelSfx effect) async {
    if (!sfxEnabled) {
      if (hapticsEnabled &&
          (effect == CitadelSfx.breakGem || effect == CitadelSfx.powerup)) {
        _triggerHaptic(heavy: effect == CitadelSfx.powerup);
      }
      return;
    }

    if (effect == CitadelSfx.bounce) {
      final now = DateTime.now();
      if (now.difference(_lastBounceTime).inMilliseconds < 45) {
        return;
      }
      _lastBounceTime = now;
    }

    final assetKey = switch (effect) {
      CitadelSfx.shoot => 'shoot',
      CitadelSfx.bounce => 'bounce',
      CitadelSfx.breakGem => 'break',
      CitadelSfx.powerup => 'powerup',
      CitadelSfx.victory => 'victory',
      CitadelSfx.gameover => 'gameover',
    };

    try {
      await _channel.invokeMethod<void>('playSfx', {
        'name': assetKey,
        'volume': effect == CitadelSfx.bounce ? 0.55 : 0.85,
      });
    } on MissingPluginException {
      _fallbackCue(effect);
    } on PlatformException {
      _fallbackCue(effect);
    }

    if (hapticsEnabled) {
      if (effect == CitadelSfx.powerup || effect == CitadelSfx.victory) {
        _triggerHaptic(heavy: true);
      } else if (effect == CitadelSfx.breakGem || effect == CitadelSfx.shoot) {
        _triggerHaptic(heavy: false);
      }
    }
  }

  Future<void> startBgm() async {
    if (!musicEnabled) return;
    try {
      await _channel.invokeMethod<void>('startBgm', {'volume': 0.32});
    } on MissingPluginException {
      // Safe no-op in widget tests or non-Android environments.
    } on PlatformException {
      // Safe no-op.
    }
  }

  Future<void> stopBgm() async {
    try {
      await _channel.invokeMethod<void>('stopBgm');
    } on MissingPluginException {
      // Safe no-op.
    } on PlatformException {
      // Safe no-op.
    }
  }

  void _fallbackCue(CitadelSfx effect) {
    if (effect == CitadelSfx.shoot || effect == CitadelSfx.powerup) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  void _triggerHaptic({required bool heavy}) {
    try {
      if (heavy) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    } catch (_) {
      // Safe no-op in headless tests.
    }
  }
}
