import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/blind_level.dart';
import '../models/poker_clip.dart';
import '../models/structure.dart';
import '../models/tournament_state.dart';
import '../services/audio_service.dart';
import '../services/storage_service.dart';

class TournamentProvider extends ChangeNotifier {
  final AudioService _audioService;
  final StorageService _storageService;

  /// Wall clock, injectable for tests.
  final DateTime Function() _now;

  TournamentProvider(
    this._audioService,
    this._storageService, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Shorter than a second so the display never skips a value.
  static const _tickInterval = Duration(milliseconds: 200);

  List<Structure> _structures = [];
  Structure? _activeStructure;
  TournamentState _state = const TournamentState();
  Timer? _timer;

  /// When the current level ends. The remaining time is derived from this
  /// rather than from counting ticks, because ticks stop while the app is
  /// suspended.
  DateTime _levelEndsAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _warningSeconds = 60;
  bool _warningFired = false;
  bool _vibrationEnabled = true;

  /// Told when the game reaches the moment of a clip.
  void Function(PokerClip clip)? onClipDue;

  List<Structure> get structures => _structures;
  Structure? get activeStructure => _activeStructure;
  TournamentState get state => _state;

  BlindLevel? get currentLevel {
    if (_activeStructure == null) return null;
    final levels = _activeStructure!.levels;
    if (_state.currentLevelIndex >= levels.length) return null;
    return levels[_state.currentLevelIndex];
  }

  BlindLevel? get peekNextLevel {
    if (_activeStructure == null) return null;
    final levels = _activeStructure!.levels;
    final nextIndex = _state.currentLevelIndex + 1;
    if (nextIndex >= levels.length) return null;
    return levels[nextIndex];
  }

  bool get isLastLevel {
    if (_activeStructure == null) return true;
    return _state.currentLevelIndex >= _activeStructure!.levels.length - 1;
  }

  bool get isWarning =>
      _state.status == TimerStatus.running &&
      _state.remainingSeconds <= _warningSeconds;

  /// The structure to offer on the start screen: the one used last, or the
  /// newest saved one if that is gone.
  Structure? get lastStructure {
    final usable = _structures.where((s) => s.levels.isNotEmpty).toList();
    if (usable.isEmpty) return null;
    final lastId = _storageService.lastStructureId;
    for (final s in usable) {
      if (s.id == lastId) return s;
    }
    return usable.reduce((a, b) => b.createdAt.isAfter(a.createdAt) ? b : a);
  }

  String get formattedTime {
    final s = _state.remainingSeconds;
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  double get levelProgress {
    if (currentLevel == null) return 0.0;
    final total = currentLevel!.durationMinutes * 60;
    if (total == 0) return 0.0;
    return 1.0 - (_state.remainingSeconds / total);
  }

  Future<void> init(int warningSeconds) async {
    _warningSeconds = warningSeconds;
    _structures = await _storageService.loadStructures();
    notifyListeners();
  }

  void selectStructure(Structure structure) {
    _activeStructure = structure;
    unawaited(_storageService.saveLastStructureId(structure.id));
    stop();
  }

  /// Returns to the start screen. The structure stays saved.
  void deselectStructure() {
    _activeStructure = null;
    stop();
  }

  void start() {
    if (currentLevel == null) return;
    if (_state.status == TimerStatus.running) return;
    if (_state.remainingSeconds <= 0) return; // tournament is over

    _state = _state.copyWith(status: TimerStatus.running);
    _runTimer();
    notifyListeners();
  }

  void pause() {
    if (_state.status != TimerStatus.running) return;
    _timer?.cancel();
    _state = _state.copyWith(status: TimerStatus.paused);
    notifyListeners();
  }

  void stop() {
    _timer?.cancel();
    _state = const TournamentState();
    _resetToCurrentLevel();
    notifyListeners();
  }

  void nextLevel() {
    if (isLastLevel) return;
    _goToLevel(_state.currentLevelIndex + 1);
  }

  void previousLevel() {
    if (_state.currentLevelIndex == 0) return;
    _goToLevel(_state.currentLevelIndex - 1);
  }

  void _goToLevel(int index) {
    final wasRunning = _state.status == TimerStatus.running;
    _timer?.cancel();
    _state = _state.copyWith(
      currentLevelIndex: index,
      status: wasRunning ? TimerStatus.running : TimerStatus.paused,
    );
    _resetToCurrentLevel(keepStatus: true);
    if (wasRunning) _runTimer();
    notifyListeners();
  }

  void _runTimer() {
    _timer?.cancel();
    _levelEndsAt = _now().add(Duration(seconds: _state.remainingSeconds));
    _timer = Timer.periodic(_tickInterval, (_) => _onTick());
  }

  void _onTick() {
    final now = _now();

    // A loop, because several levels may have ended while the app was suspended.
    var levelChanged = false;
    while (!now.isBefore(_levelEndsAt)) {
      if (isLastLevel) {
        _timer?.cancel();
        _state = _state.copyWith(status: TimerStatus.stopped, remainingSeconds: 0);
        _alertLevelEnd();
        notifyListeners();
        return;
      }
      _state = _state.copyWith(currentLevelIndex: _state.currentLevelIndex + 1);
      _resetToCurrentLevel(keepStatus: true);
      _levelEndsAt = _levelEndsAt.add(Duration(seconds: _state.remainingSeconds));
      levelChanged = true;
    }

    final remaining =
        (_levelEndsAt.difference(now).inMilliseconds / 1000).ceil();
    if (!levelChanged && remaining == _state.remainingSeconds) return;
    final previous = _state.remainingSeconds;
    _state = _state.copyWith(remainingSeconds: remaining);

    // After a gap, such as a suspended app, the moment has passed.
    if (!levelChanged && previous - remaining <= 3) {
      final clip = _clipDue(previous, remaining);
      if (clip != null) onClipDue?.call(clip);
    }

    // Levels no longer than the warning time get no separate warning.
    final warningDue = !_warningFired &&
        remaining <= _warningSeconds &&
        currentLevel!.durationMinutes * 60 > _warningSeconds;
    if (warningDue) _warningFired = true;

    if (levelChanged) {
      _alertLevelEnd();
    } else if (remaining <= 3) {
      _audioService.playCountdown();
    } else if (warningDue) {
      _audioService.playWarning();
    }

    notifyListeners();
  }

  /// The clip whose moment lies between two values of the remaining time.
  PokerClip? _clipDue(int previous, int remaining) {
    final level = currentLevel!;
    for (final clip in PokerClip.values) {
      final at = clip.dueAt(level, _state.currentLevelIndex);
      if (at != null && previous > at && remaining <= at) return clip;
    }
    return null;
  }

  void _alertLevelEnd() {
    _audioService.playLevelEnd();
    if (_vibrationEnabled) unawaited(HapticFeedback.vibrate());
  }

  void _resetToCurrentLevel({bool keepStatus = false}) {
    if (_activeStructure == null) return;
    if (_state.currentLevelIndex >= _activeStructure!.levels.length) return;
    final level = _activeStructure!.levels[_state.currentLevelIndex];
    _warningFired = false;
    _state = _state.copyWith(
      remainingSeconds: level.durationMinutes * 60,
      status: keepStatus ? _state.status : TimerStatus.stopped,
    );
  }

  // Structure CRUD
  Future<void> addStructure(Structure structure) async {
    await _storageService.saveStructure(structure);
    _structures = await _storageService.loadStructures();
    notifyListeners();
  }

  Future<void> updateStructure(Structure structure) async {
    // Before storing it: the next edit builds on what is shown.
    if (_activeStructure?.id == structure.id) {
      _activeStructure = structure;
      stop();
    }
    await _storageService.saveStructure(structure);
    _structures = await _storageService.loadStructures();
    notifyListeners();
  }

  Future<void> deleteStructure(String id) async {
    await _storageService.deleteStructure(id);
    _structures = await _storageService.loadStructures();
    if (_activeStructure?.id == id) {
      _activeStructure = null;
      stop();
    }
    notifyListeners();
  }

  void updateWarningSeconds(int seconds) {
    _warningSeconds = seconds;
  }

  void setSoundEnabled(bool enabled) {
    _audioService.soundEnabled = enabled;
  }

  void setVibrationEnabled(bool enabled) {
    _vibrationEnabled = enabled;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _audioService.dispose();
    super.dispose();
  }
}
