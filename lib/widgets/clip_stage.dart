import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../models/poker_clip.dart';

/// Plays clips over the table, one at a time, without taking any touches.
class ClipStage extends StatefulWidget {
  const ClipStage({super.key});

  @override
  State<ClipStage> createState() => ClipStageState();
}

class ClipStageState extends State<ClipStage> with TickerProviderStateMixin {
  /// Kept free at the top, so that the blinds stay readable.
  static const _headroom = 150.0;

  late final AnimationController _motion;
  late final AnimationController _presence;

  PokerClip? _playing;
  LottieComposition? _composition;
  PokerClip? _wanted;

  @override
  void initState() {
    super.initState();
    // Both keep their speed when the device has animations turned off, which
    // would otherwise rush a clip through in a fraction of a second.
    _motion = AnimationController(
      vsync: this,
      animationBehavior: AnimationBehavior.preserve,
    );
    _presence = AnimationController(
      vsync: this,
      value: 1,
      duration: const Duration(milliseconds: 200),
      animationBehavior: AnimationBehavior.preserve,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _preload());
  }

  @override
  void dispose() {
    _motion.dispose();
    _presence.dispose();
    super.dispose();
  }

  /// Has every clip parsed and its pictures decoded before it is needed. One
  /// after the other, to leave a slow device some air.
  Future<void> _preload() async {
    if (!mounted) return;
    // The small pictures first: the panel may be opened right away.
    await Future.wait([
      for (final clip in PokerClip.values)
        precacheImage(AssetImage(clip.thumbnail), context, onError: (_, _) {}),
    ]);
    if (!mounted) return;
    for (final clip in PokerClip.values) {
      await _load(clip);
      if (!mounted) return;
    }
  }

  /// Loaded clips stay in the cache of the lottie package.
  Future<LottieComposition?> _load(PokerClip clip) async {
    try {
      return await AssetLottie(clip.asset, backgroundLoading: true).load();
    } catch (e) {
      // The timer matters more than a clip.
      debugPrint('Clip ${clip.name} not loaded: $e');
      return null;
    }
  }

  /// Plays [clip] now, in place of another one.
  void play(PokerClip clip) {
    final leaving = _presence.status == AnimationStatus.reverse;
    if (_playing == clip && !leaving) return;
    _wanted = clip;
    if (_playing == null) {
      _playWanted();
    } else if (!leaving) {
      _presence.reverse().then((_) => _finish());
    }
  }

  /// Plays [clip] as soon as no other one is playing.
  void cue(PokerClip clip) {
    _wanted ??= clip;
    if (_playing == null) _playWanted();
  }

  Future<void> _playWanted() async {
    final clip = _wanted;
    if (clip == null) return;
    final composition = await _load(clip);
    if (!mounted || _wanted != clip || _playing != null) return;
    _wanted = null;
    if (composition == null) return;
    setState(() {
      _playing = clip;
      _composition = composition;
    });
    _presence.value = 1;
    _motion.duration = composition.duration;
    // Completes only when the clip has reached its end.
    unawaited(_motion.forward(from: 0).then((_) => _finish()));
  }

  void _finish() {
    if (!mounted) return;
    _motion.stop();
    setState(() {
      _playing = null;
      _composition = null;
    });
    _playWanted();
  }

  @override
  Widget build(BuildContext context) {
    final clip = _playing;
    final composition = _composition;
    if (clip == null || composition == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stage = constraints.biggest;
            final height = stage.height - _headroom;
            final scale = height / composition.bounds.height;
            final width = composition.bounds.width * scale;
            var left = (stage.width - width) / 2;
            // His walk to the cashier starts this far, in units of the clip,
            // from its edge. On a very wide screen it moves left, or he would
            // appear out of thin air.
            if (clip == PokerClip.buyIn) left = min(left, -169 * scale);
            Widget picture = Lottie(
              key: ValueKey(clip),
              composition: composition,
              controller: _motion,
              frameRate: FrameRate.composition,
              fit: BoxFit.fill,
            );
            if (clip == PokerClip.deuces) {
              picture = _acrossTheTable(picture, composition, stage.width, scale);
            }
            return Stack(
              children: [
                Positioned(
                  left: left,
                  bottom: 0,
                  width: width,
                  height: height,
                  child: FadeTransition(opacity: _presence, child: picture),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Lengthens the walks of the deuces clip, so that they start and end
  /// beyond the edges of a table of any width.
  Widget _acrossTheTable(
    Widget picture,
    LottieComposition composition,
    double stageWidth,
    double scale,
  ) {
    // Frames of the clip, and distances in its units from where he stops.
    const entered = 39, leaves = 124, last = 203;
    const entry = 693, exit = 675, halfBody = 160;

    final edge = stageWidth / 2 + halfBody * scale;
    final before = max(0.0, edge - entry * scale);
    final after = max(0.0, edge - exit * scale);
    return AnimatedBuilder(
      animation: _motion,
      child: picture,
      builder: (context, child) {
        // In step with the drawn frame, or he would tremble.
        final frame = composition.durationFrames *
            composition.roundProgress(_motion.value, frameRate: FrameRate.composition);
        final dx = frame < entered
            ? -before * (1 - frame / entered)
            : after * ((frame - leaves) / (last - leaves)).clamp(0, 1);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}
