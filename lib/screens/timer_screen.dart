import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/blind_level.dart';
import '../models/tournament_state.dart';
import '../providers/tournament_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/felt_theme.dart';
import '../utils/formatters.dart';
import '../widgets/poker_chip.dart';
import '../widgets/table_controls.dart';
import '../widgets/table_surface.dart';
import '../widgets/timer_chip.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    final settings = context.read<SettingsProvider>();
    if (settings.keepAwake) WakelockPlus.enable();
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    WakelockPlus.disable();
    super.dispose();
  }

  Future<void> _goBack(TournamentProvider provider) async {
    final inProgress = provider.state.status != TimerStatus.stopped;
    if (inProgress) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Leave Tournament'),
          content: const Text('The timer will stop and reset to Level 1.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Leave'),
            ),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    provider.stop();
    Navigator.pop(context);
  }

  void _confirmNewGame(BuildContext context, TournamentProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Game'),
        content: const Text('Reset blinds to Level 1 and start a new game?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              provider.stop();
              Navigator.pop(ctx);
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The system back gesture must behave like the back button; otherwise the
    // timer keeps running behind the home screen.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack(context.read<TournamentProvider>());
      },
      child: Scaffold(
        body: TableSurface(
          child: Consumer<TournamentProvider>(
            builder: (context, provider, _) {
              final level = provider.currentLevel;
              if (level == null) {
                return Center(
                  child: Text('No structure selected', style: FeltType.text(32)),
                );
              }
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragEnd: (details) {
                  if (details.primaryVelocity! < -200) {
                    provider.nextLevel();
                  } else if (details.primaryVelocity! > 200) {
                    provider.previousLevel();
                  }
                },
                child: SafeArea(child: _buildTable(provider, level)),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTable(TournamentProvider provider, BlindLevel level) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final chip = min(constraints.maxHeight - 84, constraints.maxWidth * 0.55);
        final row = SizedBox(
          height: min(constraints.maxHeight, chip + 96),
          child: Row(
            children: [
              const SizedBox(width: 40),
              TimerChip(
                size: chip,
                levelIndex: provider.state.currentLevelIndex,
                levelCount: provider.activeStructure!.levels.length,
                level: level,
                time: provider.formattedTime,
                remainingSeconds: provider.state.remainingSeconds,
                remaining: 1 - provider.levelProgress,
                status: provider.state.status,
                warning: provider.isWarning,
              ),
              const SizedBox(width: 48),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 46),
                  child: RepaintBoundary(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Stakes(level: level, index: provider.state.currentLevelIndex),
                        const Spacer(),
                        _Upcoming(provider: provider),
                        const Spacer(),
                        _Controls(
                          provider: provider,
                          onNewGame: () => _confirmNewGame(context, provider),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 56),
            ],
          ),
        );
        // The round chip leaves the corner free for the way out, apart from
        // the controls used during play.
        return Stack(
          children: [
            Center(child: row),
            Positioned(
              left: 50,
              bottom: 50,
              child: TableButton(
                icon: Icons.arrow_back,
                tooltip: 'Back',
                iconSize: 50,
                onPressed: () => _goBack(provider),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// What everyone has to post now.
class _Stakes extends StatelessWidget {
  final BlindLevel level;
  final int index;

  const _Stakes({required this.level, required this.index});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 600),
      // One after the other: two sets of figures on top of each other would
      // be unreadable.
      switchInCurve: const Interval(0.5, 1),
      switchOutCurve: const Interval(0.5, 1),
      child: Column(
        key: ValueKey(index),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 60,
            child: Row(
              children: [
                Text(
                  level.isBreak ? 'No blinds' : 'Blinds',
                  style: FeltType.text(36, color: Felt.boneMuted, weight: 600),
                ),
                const SizedBox(width: 20),
                if (!level.isBreak && level.ante > 0)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        'Ante ${formatChips(level.ante)}',
                        style: FeltType.display(56),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 164,
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                levelLabel(level),
                maxLines: 1,
                style: FeltType.display(180, weight: 680).copyWith(height: 0.95),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The next level as a big row, the two after it as small ones.
class _Upcoming extends StatelessWidget {
  final TournamentProvider provider;

  const _Upcoming({required this.provider});

  static String _duration(int seconds) =>
      seconds < 60 ? '$seconds s' : formatDuration((seconds / 60).ceil());

  @override
  Widget build(BuildContext context) {
    final state = provider.state;
    final levels = provider.activeStructure!.levels;
    final first = state.currentLevelIndex + 1;
    final finished = state.status == TimerStatus.stopped && state.remainingSeconds == 0;
    final toBreak = provider.secondsToNextBreak;
    // Right before a break the next chip already says it.
    final showBreak = toBreak != null && !levels[first].isBreak;

    if (first >= levels.length) {
      return Text(
        finished ? 'Tournament over' : 'Final Level',
        style: FeltType.display(64),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Next', style: FeltType.text(36, color: Felt.boneMuted, weight: 600)),
            const SizedBox(width: 20),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  showBreak
                      ? 'Break in ${_duration(toBreak)}'
                      : '${_duration(provider.remainingTournamentSeconds)} to play',
                  style: FeltType.text(30, color: Felt.boneMuted),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _row(first, levels[first], chip: 96, label: 70, details: 30),
        if (first + 1 < levels.length) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              for (var i = first + 1; i < first + 3; i++) ...[
                if (i > first + 1) const SizedBox(width: 16),
                Expanded(
                  child: i < levels.length
                      ? _row(i, levels[i], chip: 60, label: 38)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _row(
    int index,
    BlindLevel level, {
    required double chip,
    required double label,
    double? details,
  }) {
    return Row(
      children: [
        LevelChip(index: index, level: level, size: chip),
        SizedBox(width: chip * 0.2),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(levelLabel(level), maxLines: 1, style: FeltType.display(label)),
          ),
        ),
        if (details != null) ...[
          const SizedBox(width: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                levelDetails(level).replaceFirst(' · ', '\n'),
                textAlign: TextAlign.right,
                style: FeltType.text(details, color: Felt.boneMuted),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  final TournamentProvider provider;
  final VoidCallback onNewGame;

  const _Controls({required this.provider, required this.onNewGame});

  @override
  Widget build(BuildContext context) {
    final running = provider.state.status == TimerStatus.running;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TableButton(
          icon: Icons.skip_previous,
          tooltip: 'Previous Level',
          size: 90,
          iconSize: 64,
          onPressed: provider.state.currentLevelIndex > 0 ? provider.previousLevel : null,
        ),
        // Filled only while it is needed to get the clock going.
        TableButton(
          icon: running ? Icons.pause : Icons.play_arrow,
          tooltip: running ? 'Pause' : 'Play',
          size: 128,
          iconSize: 84,
          primary: !running,
          onPressed: running
              ? provider.pause
              : provider.state.remainingSeconds > 0
                  ? provider.start
                  : null,
        ),
        TableButton(
          icon: Icons.skip_next,
          tooltip: 'Next Level',
          size: 90,
          iconSize: 64,
          onPressed: !provider.isLastLevel ? provider.nextLevel : null,
        ),
        TableButton(
          icon: Icons.refresh,
          tooltip: 'New Game',
          size: 78,
          iconSize: 54,
          onPressed: onNewGame,
        ),
      ],
    );
  }
}
