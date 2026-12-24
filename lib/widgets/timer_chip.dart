import 'dart:math';

import 'package:flutter/material.dart';

import '../models/blind_level.dart';
import '../models/tournament_state.dart';
import '../theme/felt_theme.dart';
import 'poker_chip.dart';

/// The clock: a chip whose edge spots wear off as the level runs out. A new
/// level turns the chip over to its next colour; near the end it goes red.
class TimerChip extends StatelessWidget {
  final double size;
  final int levelIndex;
  final int levelCount;
  final BlindLevel level;
  final String time;
  final int remainingSeconds;

  /// Share of the level still to play.
  final double remaining;
  final TimerStatus status;
  final bool warning;

  const TimerChip({
    super.key,
    required this.size,
    required this.levelIndex,
    required this.levelCount,
    required this.level,
    required this.time,
    required this.remainingSeconds,
    required this.remaining,
    required this.status,
    required this.warning,
  });

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final current = ValueKey(levelIndex);
    return RepaintBoundary(
      child: _Beat(
        // One beat when the warning starts, then one for each last second.
        trigger: !warning ? null : min(remainingSeconds, 11),
        enabled: !still,
        child: AnimatedSwitcher(
          duration: still ? Duration.zero : const Duration(milliseconds: 700),
          transitionBuilder: (child, animation) => AnimatedBuilder(
            animation: animation,
            child: child,
            builder: (_, child) {
              // The old face turns away in the first half, the new one appears
              // in the second.
              final t = animation.value;
              if (t < 0.5) return const SizedBox.shrink();
              final away = Curves.easeOut.transform(1 - (t - 0.5) * 2) * pi / 2;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0006)
                  ..rotateY(child!.key == current ? -away : away),
                child: child,
              );
            },
          ),
          child: SizedBox.square(
            key: current,
            dimension: size,
            child: _buildFace(still),
          ),
        ),
      ),
    );
  }

  Widget _buildFace(bool still) {
    final paused = status == TimerStatus.paused;
    final finished = status == TimerStatus.stopped && remainingSeconds == 0;
    var body = Felt.chipFor(levelIndex, isBreak: level.isBreak);
    if (paused || finished) {
      body = Color.lerp(body, const Color(0xFF3A5050), 0.6)!;
    }
    final inlay = warning ? Felt.warningInlay : ChipPainter.inlayOf(body);
    if (warning) body = Felt.warning;

    final note = switch (status) {
      TimerStatus.paused => 'Paused',
      TimerStatus.stopped => finished ? 'Finished' : 'Ready',
      TimerStatus.running => 'of ${level.durationMinutes} min',
    };
    final noteColor = warning || paused || finished ? Felt.bone : Felt.boneMuted;
    final face = size * ChipPainter.inlayShare;

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: body),
      duration: still ? Duration.zero : const Duration(milliseconds: 450),
      builder: (_, bodyColor, _) => TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: inlay),
        duration: still ? Duration.zero : const Duration(milliseconds: 450),
        builder: (_, inlayColor, child) => CustomPaint(
          painter: ChipPainter(
            body: bodyColor!,
            inlay: inlayColor!,
            spot: paused ? Felt.boneMuted : Felt.bone,
            spots: 24,
            remaining: remaining,
          ),
          child: child,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: face * 0.91,
              height: face * 0.5,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  time,
                  style: FeltType.display(face * 0.5, weight: 640)
                      .copyWith(height: 1, letterSpacing: face * 0.003),
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0, -0.52),
              child: Text(
                level.isBreak ? 'Break' : 'Level ${levelIndex + 1} of $levelCount',
                style: FeltType.display(size * 0.068),
              ),
            ),
            Align(
              alignment: const Alignment(0, 0.52),
              child: Text(
                note,
                style: FeltType.display(size * 0.068, color: noteColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Swells its child once whenever [trigger] changes to a value.
class _Beat extends StatefulWidget {
  final int? trigger;
  final bool enabled;
  final Widget child;

  const _Beat({required this.trigger, required this.enabled, required this.child});

  @override
  State<_Beat> createState() => _BeatState();
}

class _BeatState extends State<_Beat> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.025), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.025, end: 1.0), weight: 2),
  ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void didUpdateWidget(_Beat old) {
    super.didUpdateWidget(old);
    if (widget.enabled && widget.trigger != null && widget.trigger != old.trigger) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}
