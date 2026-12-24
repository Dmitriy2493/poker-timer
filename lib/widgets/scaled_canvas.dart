import 'dart:math';

import 'package:flutter/material.dart';

/// Lays the whole app out on a canvas of about [design] units and scales the
/// result to the screen, so that every panel shows the same picture: type,
/// strokes, icons, tap targets, sheets and dialogs alike.
///
/// The scale is the smaller of the width and height ratios, without limits.
/// The canvas is never smaller than [design]; whatever the aspect ratio leaves
/// over is given to the layout as extra space, not letterboxed.
class ScaledCanvas extends StatelessWidget {
  static const design = Size(1280, 720);

  final Widget child;

  const ScaledCanvas({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scale = min(
      media.size.width / design.width,
      media.size.height / design.height,
    );
    // The window has no size yet for the first frames on some devices.
    if (scale <= 0) return const SizedBox.shrink();

    final canvas = media.size / scale;
    return MediaQuery(
      data: media.copyWith(
        size: canvas,
        devicePixelRatio: media.devicePixelRatio * scale,
        padding: media.padding / scale,
        viewPadding: media.viewPadding / scale,
        viewInsets: media.viewInsets / scale,
        systemGestureInsets: media.systemGestureInsets / scale,
        // Type already grows with the screen.
        textScaler: TextScaler.noScaling,
        displayFeatures: const [],
      ),
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox.fromSize(size: canvas, child: child),
      ),
    );
  }
}
