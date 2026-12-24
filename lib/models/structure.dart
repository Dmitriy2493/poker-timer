import 'dart:convert';
import 'package:hive/hive.dart';
import 'blind_level.dart';

part 'structure.g.dart';

@HiveType(typeId: 1)
class Structure extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  List<BlindLevel> levels;

  @HiveField(3)
  DateTime createdAt;

  Structure({
    required this.id,
    required this.name,
    required this.levels,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'levels': levels.map((l) => l.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Structure.fromJson(Map<String, dynamic> json) => Structure(
        id: json['id'] as String,
        name: json['name'] as String,
        levels: (json['levels'] as List)
            .map((l) => BlindLevel.fromJson(Map<String, dynamic>.from(l as Map)))
            .toList(),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  String toJsonString() => jsonEncode(toJson());

  factory Structure.fromJsonString(String jsonString) =>
      Structure.fromJson(jsonDecode(jsonString) as Map<String, dynamic>);

  int get totalDurationMinutes =>
      levels.fold(0, (sum, l) => sum + l.durationMinutes);

  /// Whether this is the standard tournament with nothing changed in it.
  bool get isStandard {
    final standard = defaultStructure();
    return name == standard.name &&
        jsonEncode(levels) == jsonEncode(standard.levels);
  }

  static Structure defaultStructure() {
    return Structure(
      id: 'default',
      name: 'Standard Tournament',
      createdAt: DateTime.now(),
      levels: [
        BlindLevel(smallBlind: 25, bigBlind: 50, ante: 0, durationMinutes: 20),
        BlindLevel(smallBlind: 50, bigBlind: 100, ante: 0, durationMinutes: 20),
        BlindLevel(smallBlind: 75, bigBlind: 150, ante: 0, durationMinutes: 20),
        BlindLevel(smallBlind: 100, bigBlind: 200, ante: 0, durationMinutes: 40),
        BlindLevel(smallBlind: 150, bigBlind: 300, ante: 0, durationMinutes: 20),
        BlindLevel(smallBlind: 200, bigBlind: 400, ante: 0, durationMinutes: 20),
        BlindLevel(smallBlind: 300, bigBlind: 600, ante: 0, durationMinutes: 15),
        BlindLevel(smallBlind: 400, bigBlind: 800, ante: 0, durationMinutes: 15),
        BlindLevel(smallBlind: 500, bigBlind: 1000, ante: 0, durationMinutes: 15),
        BlindLevel(smallBlind: 600, bigBlind: 1200, ante: 0, durationMinutes: 15),
        BlindLevel(smallBlind: 750, bigBlind: 1500, ante: 0, durationMinutes: 15),
        BlindLevel(smallBlind: 1000, bigBlind: 2000, ante: 0, durationMinutes: 15),
        BlindLevel(smallBlind: 1500, bigBlind: 3000, ante: 0, durationMinutes: 10),
        BlindLevel(smallBlind: 2000, bigBlind: 4000, ante: 0, durationMinutes: 10),
        BlindLevel(smallBlind: 3000, bigBlind: 6000, ante: 0, durationMinutes: 10),
        BlindLevel(smallBlind: 4000, bigBlind: 8000, ante: 0, durationMinutes: 10),
        BlindLevel(smallBlind: 5000, bigBlind: 10000, ante: 0, durationMinutes: 10),
        BlindLevel(smallBlind: 6000, bigBlind: 12000, ante: 0, durationMinutes: 5),
        BlindLevel(smallBlind: 8000, bigBlind: 16000, ante: 0, durationMinutes: 5),
        BlindLevel(smallBlind: 10000, bigBlind: 20000, ante: 0, durationMinutes: 5),
        BlindLevel(smallBlind: 15000, bigBlind: 30000, ante: 0, durationMinutes: 5),
      ],
    );
  }
}
