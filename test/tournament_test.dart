import 'package:flutter_test/flutter_test.dart';
import 'package:poker_timer/models/blind_level.dart';
import 'package:poker_timer/models/poker_clip.dart';
import 'package:poker_timer/models/structure.dart';
import 'package:poker_timer/models/tournament_state.dart';
import 'package:poker_timer/providers/tournament_provider.dart';
import 'package:poker_timer/services/storage_service.dart';
import 'package:poker_timer/utils/formatters.dart';

import 'support/fake_audio.dart';

class MemoryStorage implements StorageService {
  @override
  String? lastStructureId;
  @override
  Future<void> saveLastStructureId(String id) async => lastStructureId = id;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeAudio audio;
  late TournamentProvider provider;
  late DateTime suspended;

  BlindLevel level(int sb, int minutes) =>
      BlindLevel(smallBlind: sb, bigBlind: sb * 2, durationMinutes: minutes);

  /// [suspended] is replaced to jump the clock without any ticks firing.
  void setUpProvider(WidgetTester tester, List<BlindLevel> levels) {
    audio = FakeAudio();
    suspended = DateTime(0);
    final base = DateTime(0);
    provider = TournamentProvider(
      audio,
      MemoryStorage(),
      now: () => tester.binding.clock.now().add(suspended.difference(base)),
    );
    provider.selectStructure(
      Structure(id: 'a', name: 'A', levels: levels, createdAt: DateTime(2026)),
    );
    addTearDown(provider.dispose);
  }

  Future<void> run(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('a level lasts exactly its duration, with each alert once', (tester) async {
    setUpProvider(tester, [level(25, 2), level(50, 2)]);
    provider.start();
    await run(tester, 119);
    expect(provider.state.currentLevelIndex, 0);
    expect(provider.formattedTime, '00:01');
    await run(tester, 1);
    expect(provider.state.currentLevelIndex, 1);
    expect(provider.formattedTime, '02:00');
    expect(audio.played, ['warning', 'countdown', 'countdown', 'countdown', 'levelEnd']);
    provider.stop();
  });

  testWidgets('clips are due once, at their moments', (tester) async {
    setUpProvider(tester, [level(25, 1), level(100, 4), level(300, 1), level(400, 1)]);
    final due = <(PokerClip, int, String)>[];
    provider.onClipDue =
        (clip) => due.add((clip, provider.state.currentLevelIndex, provider.formattedTime));
    provider.start();
    await run(tester, 10);
    provider.pause();
    await run(tester, 60);
    provider.start();
    await run(tester, 7 * 60);
    expect(due, [
      (PokerClip.deuces, 0, '00:35'),
      (PokerClip.smoke, 1, '03:00'),
      (PokerClip.rebuy, 2, '00:35'),
    ]);
  });

  testWidgets('a clip whose moment passed while suspended is left out', (tester) async {
    setUpProvider(tester, [level(25, 5)]);
    final due = <PokerClip>[];
    provider.onClipDue = due.add;
    provider.start();
    await run(tester, 5);
    suspended = suspended.add(const Duration(minutes: 1));
    await run(tester, 60);
    expect(due, isEmpty);
    provider.stop();
  });

  testWidgets('time spent suspended counts, across levels', (tester) async {
    setUpProvider(tester, [level(25, 2), level(50, 2), level(75, 10)]);
    provider.start();
    await run(tester, 1);
    suspended = suspended.add(const Duration(minutes: 5));
    await run(tester, 1);
    expect(provider.state.currentLevelIndex, 2);
    expect(provider.state.remainingSeconds, 14 * 60 - 302);
    expect(audio.played, ['levelEnd']);
    provider.stop();
  });

  testWidgets('paused time does not count', (tester) async {
    setUpProvider(tester, [level(25, 2)]);
    provider.start();
    await run(tester, 10);
    provider.pause();
    await run(tester, 30);
    expect(provider.state.remainingSeconds, 110);
    provider.start();
    await run(tester, 10);
    expect(provider.state.remainingSeconds, 100);
    provider.stop();
  });

  testWidgets('the tournament ends after the last level', (tester) async {
    setUpProvider(tester, [level(25, 1)]);
    provider.start();
    await run(tester, 65);
    expect(provider.state.status, TimerStatus.stopped);
    expect(provider.formattedTime, '00:00');
    provider.start();
    await run(tester, 2);
    expect(audio.played.where((s) => s == 'levelEnd'), hasLength(1));
  });

  test('the standard tournament has 21 rising levels in 5 hours', () {
    final structure = Structure.defaultStructure();
    final blinds = structure.levels.map((l) => l.smallBlind).toList();
    expect(blinds, hasLength(21));
    expect(blinds, [...blinds]..sort());
    expect(structure.levels.last.bigBlind, 30000);
    expect(structure.totalDurationMinutes, 300);
  });

  test('suggested levels use payable blinds', () {
    expect(BlindLevel.following([]).smallBlind, 25);
    expect(BlindLevel.following([level(25, 20)]).smallBlind, 40);
    expect(BlindLevel.following([level(75, 20)]).smallBlind, 125);
    expect(BlindLevel.following([level(1, 20)]).smallBlind, 2);
    expect(BlindLevel.following([level(5000, 20)]).bigBlind, 15000);
  });

  test('chip amounts are shortened without rounding', () {
    expect(formatChips(750), '750');
    expect(formatChips(1000), '1K');
    expect(formatChips(1125), '1.125K');
    expect(formatChips(10000), '10K');
    expect(formatChips(1500000), '1.5M');
  });
}
