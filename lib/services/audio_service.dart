import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioService {
  final AudioPlayer _player = AudioPlayer();
  bool soundEnabled = true;

  Future<void> playLevelEnd() => _play('sounds/level_end.wav');

  Future<void> playWarning() => _play('sounds/warning.wav');

  Future<void> playCountdown() => _play('sounds/countdown.wav');

  Future<void> _play(String asset) async {
    if (!soundEnabled) return;
    try {
      await _player.play(AssetSource(asset));
    } catch (e) {
      // A failed beep must not disturb the running timer.
      debugPrint('Could not play $asset: $e');
    }
  }

  void dispose() {
    _player.dispose();
  }
}
