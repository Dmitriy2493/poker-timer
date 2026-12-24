import 'package:hive/hive.dart';

part 'blind_level.g.dart';

@HiveType(typeId: 0)
class BlindLevel extends HiveObject {
  @HiveField(0)
  int smallBlind;

  @HiveField(1)
  int bigBlind;

  @HiveField(2)
  int ante;

  @HiveField(3)
  int durationMinutes;

  @HiveField(4)
  bool isBreak;

  @HiveField(5)
  String? label;

  BlindLevel({
    required this.smallBlind,
    required this.bigBlind,
    this.ante = 0,
    required this.durationMinutes,
    this.isBreak = false,
    this.label,
  });

  BlindLevel copyWith({
    int? smallBlind,
    int? bigBlind,
    int? ante,
    int? durationMinutes,
    bool? isBreak,
    String? label,
  }) {
    return BlindLevel(
      smallBlind: smallBlind ?? this.smallBlind,
      bigBlind: bigBlind ?? this.bigBlind,
      ante: ante ?? this.ante,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      isBreak: isBreak ?? this.isBreak,
      label: label ?? this.label,
    );
  }

  Map<String, dynamic> toJson() => {
        'smallBlind': smallBlind,
        'bigBlind': bigBlind,
        'ante': ante,
        'durationMinutes': durationMinutes,
        'isBreak': isBreak,
        'label': label,
      };

  factory BlindLevel.fromJson(Map<String, dynamic> json) => BlindLevel(
        smallBlind: json['smallBlind'] as int,
        bigBlind: json['bigBlind'] as int,
        ante: json['ante'] as int? ?? 0,
        durationMinutes: json['durationMinutes'] as int,
        isBreak: json['isBreak'] as bool? ?? false,
        label: json['label'] as String?,
      );

  /// A suggested level to follow [levels]: blinds go up about 1.5 times,
  /// rounded to amounts that can be paid with ordinary chips.
  factory BlindLevel.following(List<BlindLevel> levels) {
    final played = levels.where((l) => !l.isBreak);
    if (played.isEmpty) {
      return BlindLevel(smallBlind: 25, bigBlind: 50, durationMinutes: 20);
    }
    final last = played.last;
    final smallBlind = _raise(last.smallBlind);
    return BlindLevel(
      smallBlind: smallBlind,
      bigBlind: last.bigBlind == last.smallBlind * 2
          ? smallBlind * 2
          : _raise(last.bigBlind),
      ante: _raise(last.ante),
      durationMinutes: last.durationMinutes,
    );
  }

  static int _raise(int amount) {
    final target = amount * 1.5;
    var step = 1;
    for (final s in const [5, 25, 100, 500, 5000]) {
      if (target >= s * 4) step = s;
    }
    return (target / step).round() * step;
  }

  String get displayName {
    if (isBreak) return label ?? 'Break';
    return label ?? '$smallBlind / $bigBlind';
  }
}
