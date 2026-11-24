// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

class PlatformWavPlayer057 {
  html.AudioElement? _bgmElement;

  void playWavDataUri(String dataUri, {bool loop = false, double volume = 0.6}) {
    try {
      if (loop) {
        _bgmElement?.pause();
        _bgmElement = html.AudioElement(dataUri)
          ..loop = true
          ..volume = volume;
        _bgmElement!.play();
      } else {
        final sfx = html.AudioElement(dataUri)..volume = volume;
        sfx.play();
      }
    } catch (_) {}
  }

  void stopBgm() {
    try {
      _bgmElement?.pause();
      _bgmElement = null;
    } catch (_) {}
  }
}
