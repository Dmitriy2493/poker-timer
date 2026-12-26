import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'models/blind_level.dart';
import 'models/structure.dart';
import 'providers/settings_provider.dart';
import 'providers/tournament_provider.dart';
import 'services/audio_service.dart';
import 'services/storage_service.dart';
import 'screens/home_screen.dart';
import 'theme/felt_theme.dart';
import 'widgets/scaled_canvas.dart';
import 'widgets/table_surface.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The pictures of the clips pass through this cache and exceed its usual
  // 100 MB, which would throw out the small ones on the chips. They stay in
  // memory with their clips anyway, so the room costs nothing.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 400 << 20;

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Init Hive
  await Hive.initFlutter();
  Hive.registerAdapter(BlindLevelAdapter());
  Hive.registerAdapter(StructureAdapter());

  // Init services
  final storageService = StorageService();
  await storageService.init();

  final audioService = AudioService();
  final settingsProvider = SettingsProvider();
  await settingsProvider.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsProvider),
        ChangeNotifierProvider(
          create: (_) => TournamentProvider(audioService, storageService),
        ),
      ],
      child: const PokerTimerApp(),
    ),
  );
}

class PokerTimerApp extends StatefulWidget {
  const PokerTimerApp({super.key});

  @override
  State<PokerTimerApp> createState() => _PokerTimerAppState();
}

class _PokerTimerAppState extends State<PokerTimerApp> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final settings = context.read<SettingsProvider>();
      final tournament = context.read<TournamentProvider>();
      tournament.setSoundEnabled(settings.soundEnabled);
      tournament.setVibrationEnabled(settings.vibrationEnabled);
      tournament.init(settings.warningSeconds);
      setState(() => _initialized = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Poker Timer 2',
      debugShowCheckedModeBanner: false,
      theme: tableTheme,
      builder: (_, child) => ScaledCanvas(child: child!),
      home: _initialized
          ? const HomeScreen()
          : const TableSurface(child: SizedBox.expand()),
    );
  }
}
