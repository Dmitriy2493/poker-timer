import 'blind_level.dart';

/// The animations played over the table. Some are due at a moment of the game,
/// the others are only played from their chips.
enum PokerClip {
  deuces,
  smoke,
  rebuy,
  allIn,
  brothers,
  happyCat,
  monkeyShoulder,
  buyIn,
  khorovod;

  String get asset => 'assets/clips/$name.json';

  /// A round picture of the clip.
  String get thumbnail => 'assets/thumbs/$name.webp';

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
