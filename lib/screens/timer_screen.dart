import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/blind_level.dart';
import '../models/poker_clip.dart';
import '../models/tournament_state.dart';
import '../providers/tournament_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/felt_theme.dart';
import '../utils/formatters.dart';
import '../widgets/clip_stage.dart';
import '../widgets/poker_chip.dart';
import '../widgets/table_controls.dart';
import '../widgets/table_surface.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  final _stage = GlobalKey<ClipStageState>();
  late final TournamentProvider _tournament;
  late final bool _animations;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    final settings = context.read<SettingsProvider>();
    if (settings.keepAwake) WakelockPlus.enable();
    _animations = settings.animationsEnabled;
    _tournament = context.read<TournamentProvider>();
    if (_animations) _tournament.onClipDue = _cue;
  }

  void _cue(PokerClip clip) => _stage.currentState?.cue(clip);

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    WakelockPlus.disable();
    // The screen of the next game may be there before this one has closed.
    if (_tournament.onClipDue == _cue) _tournament.onClipDue = null;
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
        body: Stack(
          fit: StackFit.expand,
          children: [
            Consumer<TournamentProvider>(
              builder: (context, provider, _) {
                final level = provider.currentLevel;
                return TableSurface(
                  warning: provider.isWarning,
                  child: level == null
                      ? Center(child: Text('No structure selected', style: FeltType.text(32)))
                      : GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onHorizontalDragEnd: (details) {
                            if (details.primaryVelocity! < -200) {
                              provider.nextLevel();
                            } else if (details.primaryVelocity! > 200) {
                              provider.previousLevel();
                            }
                          },
                          child: SafeArea(child: _buildTable(provider, level)),
                        ),
                );
              },
            ),
            if (_animations) ClipStage(key: _stage),
          ],
        ),
      ),
    );
  }

  Widget _buildTable(TournamentProvider provider, BlindLevel level) {
    final status = provider.state.status;
    final finished = status == TimerStatus.stopped && provider.state.remainingSeconds == 0;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              children: [
                SizedBox(
                  height: 124,
                  child: Row(
                    children: [
                      TableButton(
                        icon: Icons.arrow_back,
                        tooltip: 'Back',
                        size: 84,
                        iconSize: 54,
                        onPressed: () => _goBack(provider),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _Stakes(level: level, index: provider.state.currentLevelIndex),
                      ),
                      const SizedBox(width: 100),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SizedBox.expand(
                      child: FittedBox(
                        child: Text(
                          provider.formattedTime,
                          // The line box is cut to the figures, so that they
                          // and not empty leading fill the space.
                          style: FeltType.display(
                            400,
                            weight: 640,
                            width: 88,
                            color: status == TimerStatus.paused ? Felt.boneMuted : Felt.bone,
                          ).copyWith(height: 0.86),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: Text(
                    switch (status) {
                      TimerStatus.paused => 'Paused',
                      TimerStatus.stopped => finished ? 'Tournament over' : 'Ready',
                      TimerStatus.running => '',
                    },
                    style: FeltType.text(34, weight: 600),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: LinearProgressIndicator(
                    value: provider.levelProgress,
                    minHeight: 16,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: const Color(0x80001503),
                    color: Felt.bone,
                  ),
                ),
                const SizedBox(height: 22),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    _Controls(
                      provider: provider,
                      onNewGame: () => _confirmNewGame(context, provider),
                    ),
                    if (_animations)
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: _ClipChips(onPressed: (clip) => _stage.currentState?.play(clip)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          SizedBox(
            width: 330,
            child: RepaintBoundary(child: TablePanel(child: _NextLevels(provider: provider))),
          ),
        ],
      ),
    );
  }
}

/// The level being played and what everyone has to post.
class _Stakes extends StatelessWidget {
  final BlindLevel level;
  final int index;

  const _Stakes({required this.level, required this.index});

  @override
  Widget build(BuildContext context) {
    final ante = !level.isBreak && level.ante > 0;
    return AnimatedSwitcher(
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 600),
      // One after the other: two sets of figures on top of each other would
      // be unreadable.
      switchInCurve: const Interval(0.5, 1),
      switchOutCurve: const Interval(0.5, 1),
      child: FittedBox(
        key: ValueKey(index),
        fit: BoxFit.scaleDown,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            if (!level.isBreak) ...[
              Text('Level ${index + 1}', style: FeltType.display(52, color: Felt.boneMuted)),
              const SizedBox(width: 32),
            ],
            Text(levelLabel(level), style: FeltType.display(108)),
            if (ante) ...[
              const SizedBox(width: 32),
              Text('Ante ${formatChips(level.ante)}', style: FeltType.display(52)),
            ],
          ],
        ),
      ),
    );
  }
}

class _NextLevels extends StatelessWidget {
  final TournamentProvider provider;

  const _NextLevels({required this.provider});

  @override
  Widget build(BuildContext context) {
    final levels = provider.activeStructure!.levels;
    final first = provider.state.currentLevelIndex + 1;
    if (first >= levels.length) {
      return Center(child: Text('Final Level', style: FeltType.display(52)));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 28, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Next Levels', style: FeltType.display(44)),
          const SizedBox(height: 12),
          for (var i = first; i < first + 3; i++)
            Expanded(
              child: i < levels.length ? _level(i, levels[i], i == first) : const SizedBox(),
            ),
        ],
      ),
    );
  }

  Widget _level(int index, BlindLevel level, bool next) {
    return Container(
      width: double.infinity,
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Felt.line, width: 1.5)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Level ${index + 1}',
              style: FeltType.text(30, color: Felt.boneMuted, weight: 600),
            ),
            Text(
              levelLabel(level),
              style: FeltType.display(next ? 72 : 56),
            ),
            Text(levelDetails(level), style: FeltType.text(28, color: Felt.boneMuted)),
          ],
        ),
      ),
    );
  }
}

/// A plain chip for each clip, to play it at any time. What they do is left
/// for the players to find out: no signs, tooltips or hover effects.
class _ClipChips extends StatelessWidget {
  final ValueChanged<PokerClip> onPressed;

  const _ClipChips({required this.onPressed});

  static const _chips = {
    PokerClip.deuces: ChipPainter(body: Color(0xFF23538F), inlay: Color(0xFF163862)),
    PokerClip.smoke: ChipPainter(body: Color(0xFF2B2826), inlay: Color(0xFF171514)),
    PokerClip.rebuy: ChipPainter(body: Color(0xFF6A3280), inlay: Color(0xFF471F57)),
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        for (final MapEntry(key: clip, value: painter) in _chips.entries)
          GestureDetector(
            key: ValueKey(clip),
            behavior: HitTestBehavior.opaque,
            onTap: () => onPressed(clip),
            child: CustomPaint(painter: painter, size: const Size.square(64)),
          ),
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
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Balances the reset button, so that play is right below the clock.
        const SizedBox(width: 132),
        TableButton(
          icon: Icons.skip_previous,
          tooltip: 'Previous Level',
          size: 100,
          iconSize: 66,
          onPressed: provider.state.currentLevelIndex > 0 ? provider.previousLevel : null,
        ),
        const SizedBox(width: 32),
        ChipButton(
          icon: running ? Icons.pause : Icons.play_arrow,
          tooltip: running ? 'Pause' : 'Play',
          size: 140,
          onPressed: running
              ? provider.pause
              : provider.state.remainingSeconds > 0
                  ? provider.start
                  : null,
        ),
        const SizedBox(width: 32),
        TableButton(
          icon: Icons.skip_next,
          tooltip: 'Next Level',
          size: 100,
          iconSize: 66,
          onPressed: !provider.isLastLevel ? provider.nextLevel : null,
        ),
        const SizedBox(width: 32),
        TableButton(
          icon: Icons.refresh,
          tooltip: 'New Game',
          size: 100,
          iconSize: 58,
          onPressed: onNewGame,
        ),
      ],
    );
  }
}
