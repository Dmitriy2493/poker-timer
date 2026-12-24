import 'blind_level.dart';

/// The animations played over the table, and when they are due.
enum PokerClip {
  deuces,
  smoke,
  rebuy;

  String get asset => 'assets/clips/$name.json';

  /// The remaining seconds of [level] at which this clip is due, if it
  /// belongs to that level at all.
  int? dueAt(BlindLevel level, int index) {
    final length = level.durationMinutes * 60;
    bool blinds(int small, int big) =>
        !level.isBreak && level.smallBlind == small && level.bigBlind == big;
    return switch (this) {
      deuces when index == 0 => length - 25,
      smoke when blinds(100, 200) => 3 * 60,
      rebuy when blinds(300, 600) => length - 25,
      _ => null,
    };
  }
}
