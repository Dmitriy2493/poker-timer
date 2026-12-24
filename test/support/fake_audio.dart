import 'package:poker_timer/services/audio_service.dart';

/// Records the sounds instead of playing them.
class FakeAudio implements AudioService {
  final played = <String>[];

  @override
  bool soundEnabled = true;
  @override
  Future<void> playCountdown() async => played.add('countdown');
  @override
  Future<void> playLevelEnd() async => played.add('levelEnd');
  @override
  Future<void> playWarning() async => played.add('warning');
  @override
  void dispose() {}
}
