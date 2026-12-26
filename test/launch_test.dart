import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show StandardMessageCodec;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:lottie/lottie.dart';
import 'package:poker_timer/main.dart';
import 'package:poker_timer/models/blind_level.dart';
import 'package:poker_timer/models/poker_clip.dart';
import 'package:poker_timer/models/structure.dart';
import 'package:poker_timer/providers/settings_provider.dart';
import 'package:poker_timer/providers/tournament_provider.dart';
import 'package:poker_timer/services/storage_service.dart';
import 'package:poker_timer/widgets/clip_panel.dart';
import 'package:poker_timer/widgets/pair_of_twos.dart';
import 'package:provider/provider.dart';

import 'support/fake_audio.dart';

void main() {
  late Directory dir;
  late StorageService storage;
  late SettingsProvider settings;

  // In real time, once: the lottie package shares a load between tests, and one
  // begun in a test that is over would never complete.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final clip in PokerClip.values) {
      await AssetLottie(clip.asset).load();
    }
  });

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMessageHandler(
      // Keeping the screen awake needs a device.
      'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
      (_) async => const StandardMessageCodec().encodeMessage(<Object?>[null]),
    );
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
    expect(find.byType(PairOfTwos), findsOneWidget);
    expect(tester.takeException(), isNull);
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
    expect(find.byType(PairOfTwos), findsOneWidget);
    await tapAndStore(tester, find.text('Continue: Friday game'));
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('a custom tournament opens after saving', (tester) async {
    await launch(tester);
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

  testWidgets('the standard tournament is stored once until it is changed', (tester) async {
    await launch(tester);
    for (var i = 0; i < 2; i++) {
      await tapAndStore(tester, find.text('Start New Tournament'));
      expect(find.text('Standard Tournament'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
    }
    expect(await storage.loadStructures(), hasLength(1));
    expect(find.textContaining('Continue:'), findsNothing);

    // A changed one is kept, and offered next to a fresh standard one.
    await tapAndStore(tester, find.text('Start New Tournament'));
    await tapAndStore(tester, find.byTooltip('Add Level'));
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Continue: Standard Tournament'), findsOneWidget);
    await tapAndStore(tester, find.text('Start New Tournament'));
    expect((await storage.loadStructures()).map((s) => s.levels.length), [22, 21]);
  });

  testWidgets('levels added in quick succession are all kept', (tester) async {
    await launch(tester);
    await tapAndStore(tester, find.text('Start New Tournament'));
    await tester.runAsync(() async {
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Add Level'));
        await tester.pump();
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect((await storage.loadStructures()).single.levels, hasLength(24));
  });

  testWidgets('the only level of a tournament cannot be deleted', (tester) async {
    await tester.runAsync(() => storage.saveStructure(named('Tiny', '1', 2020)));
    await launch(tester);
    await tapAndStore(tester, find.text('Continue: Tiny'));
    await tester.tap(find.text('1 / 2'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Blinds'), findsOneWidget);
    expect(find.text('Delete Level'), findsNothing);
  });

  testWidgets('cancelling a custom tournament stores nothing', (tester) async {
    await launch(tester);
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
      await launch(tester);
      await tapAndStore(tester, find.text('Start New Tournament'));
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();
      expect(find.text('20:00'), findsOneWidget);
      expect(tester.takeException(), isNull);

      expect(find.byTooltip('Pause'), findsOneWidget); // already running
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Leave Tournament'), findsOneWidget);
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(find.text('25 / 50'), findsOneWidget);
    });
  }

  /// Lets a tapped clip load, which needs real time.
  Future<void> load(WidgetTester tester) async {
    for (var i = 0; i < 100 && find.byType(Lottie).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    expect(find.byType(Lottie), findsOneWidget);
  }

  Future<void> choose(WidgetTester tester, PokerClip clip) async {
    await tester.tap(find.byType(ClipPanelChip));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(ValueKey(clip)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BottomSheet), findsNothing);
  }

  testWidgets('the panel of clips closes by itself, but not under a finger', (tester) async {
    await launch(tester);
    await tapAndStore(tester, find.text('Start New Tournament'));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ClipPanelChip));
    await tester.pumpAndSettle();
    for (final clip in PokerClip.values) {
      expect(find.byKey(ValueKey(clip)).hitTestable(), findsOneWidget);
    }
    await tester.pump(const Duration(seconds: 6));
    await tester.drag(find.byKey(const ValueKey(PokerClip.smoke)), const Offset(30, 0));
    await tester.pump(const Duration(seconds: 6));
    expect(find.byKey(const ValueKey(PokerClip.smoke)), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey(PokerClip.smoke)), findsNothing);
    expect(find.byTooltip('Pause').hitTestable(), findsOneWidget);
  });

  testWidgets('chips play the clips over a running clock that stays usable', (tester) async {
    await launch(tester);
    await tapAndStore(tester, find.text('Start New Tournament'));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    for (final MapEntry(key: chip, value: seconds) in {
      PokerClip.deuces: 6.8,
      PokerClip.smoke: 8.0,
      PokerClip.rebuy: 4.2,
      PokerClip.allIn: 8.0,
      PokerClip.brothers: 7.5,
      PokerClip.happyCat: 5.3,
      PokerClip.monkeyShoulder: 6.4,
      PokerClip.buyIn: 7.8,
      PokerClip.khorovod: 7.0,
    }.entries) {
      await choose(tester, chip);
      await load(tester);
      await tester.pump(Duration(milliseconds: (seconds * 1000).round() - 700));
      expect(find.byType(Lottie), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(find.byType(Lottie), findsNothing);
    }

    // Another chip takes over; one clip at a time.
    await choose(tester, PokerClip.smoke);
    await load(tester);
    await tester.pump(const Duration(seconds: 4));
    await choose(tester, PokerClip.rebuy);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await load(tester);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.text('Paused'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 4300));
    await tester.pump();
    expect(find.byType(Lottie), findsNothing);
  });

  testWidgets('clips stay due when a new game starts while the last one closes', (tester) async {
    await launch(tester);
    await tapAndStore(tester, find.text('Start New Tournament'));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    final tournament = tester.element(find.byTooltip('Pause')).read<TournamentProvider>();
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(tournament.onClipDue, isNotNull);
    tournament.stop();
  });

  testWidgets('animations can be turned off', (tester) async {
    await tester.runAsync(() => settings.setAnimationsEnabled(false));
    await launch(tester);
    await tapAndStore(tester, find.text('Start New Tournament'));
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.byType(ClipPanelChip), findsNothing);
  });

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
