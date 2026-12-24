import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:poker_timer/main.dart';
import 'package:poker_timer/models/blind_level.dart';
import 'package:poker_timer/models/structure.dart';
import 'package:poker_timer/providers/settings_provider.dart';
import 'package:poker_timer/providers/tournament_provider.dart';
import 'package:poker_timer/services/storage_service.dart';
import 'package:poker_timer/widgets/pocket_hand.dart';
import 'package:provider/provider.dart';

import 'support/fake_audio.dart';

void main() {
  late Directory dir;
  late StorageService storage;
  late SettingsProvider settings;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('poker_timer_test');
    Hive.init(dir.path);
    storage = StorageService();
    await storage.init();
    settings = SettingsProvider();
    await settings.init();
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  Future<void> launch(WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider(
            create: (_) => TournamentProvider(FakeAudio(), storage),
          ),
        ],
        child: const PokerTimerApp(),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
  }

  testWidgets('first launch shows the start screen with the cards', (tester) async {
    await launch(tester);
    expect(find.text('Start New Tournament'), findsOneWidget);
    expect(find.byType(PocketHand), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap on the cards deals another hand', (tester) async {
    await launch(tester);
    expect(find.text('Ducks'), findsOneWidget);
    await tester.tap(find.byType(PocketHand));
    await tester.pumpAndSettle();
    expect(find.text('Ducks'), findsNothing);
    expect(
      Hand.all.where((h) => find.text(h.nickname).evaluate().isNotEmpty),
      hasLength(1),
    );
  });

  /// Taps something that writes to Hive, which needs real time to finish.
  Future<void> tapAndStore(WidgetTester tester, Finder finder) async {
    await tester.runAsync(() async {
      await tester.tap(finder);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
  }

  Structure named(String name, String id, int year) => Structure(
        id: id,
        name: name,
        createdAt: DateTime(year),
        levels: [BlindLevel(smallBlind: 1, bigBlind: 2, durationMinutes: 5)],
      );

  testWidgets('relaunch offers the last used tournament, not the first stored', (tester) async {
    await tester.runAsync(() async {
      await storage.saveStructure(named('Oldest', '1', 2020));
      await storage.saveStructure(named('Friday game', '2', 2021));
      await storage.saveStructure(named('Newest', '3', 2022));
      await storage.saveLastStructureId('2');
    });
    await launch(tester);
    expect(find.byType(PocketHand), findsOneWidget);
    await tapAndStore(tester, find.text('Continue: Friday game'));
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('a custom tournament opens after saving', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Start New Tournament'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom Tournament'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Level'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    await tapAndStore(tester, find.text('Save'));
    expect(find.text('Custom Tournament'), findsOneWidget);
    expect(find.text('25 / 50'), findsOneWidget);
  });

  testWidgets('cancelling a custom tournament stores nothing', (tester) async {
    await launch(tester);
    await tester.tap(find.text('Start New Tournament'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom Tournament'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Start New Tournament'), findsOneWidget);
    expect(await storage.loadStructures(), isEmpty);
  });

  for (final size in const [Size(960, 540), Size(1280, 800), Size(1920, 1080), Size(3840, 2160)]) {
    testWidgets('timer fits $size; system back asks, then stops', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => storage.saveStructure(Structure.defaultStructure()));
      await launch(tester);
      await tapAndStore(tester, find.textContaining('Continue:'));
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(find.text('20:00'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byIcon(Icons.play_arrow).last);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Leave Tournament'), findsOneWidget);
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(find.text('25 / 50'), findsOneWidget);
    });
  }

  testWidgets('panels of any size show the same picture', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    await launch(tester);
    Future<Rect> startButton(Size size) async {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      return tester.getRect(find.text('Start New Tournament'));
    }

    final small = await startButton(const Size(960, 540));
    final large = await startButton(const Size(3840, 2160));
    expect(large.width, closeTo(small.width * 4, 0.1));
    expect(large.top, closeTo(small.top * 4, 0.1));

    await startButton(const Size(400, 800)); // not designed for, must not throw
    expect(tester.takeException(), isNull);
  });
}
