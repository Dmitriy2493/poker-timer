import 'dart:math';

import 'package:flutter/material.dart';

import '../models/blind_level.dart';
import '../theme/felt_theme.dart';

/// Paints a chip from above. [remaining] of its edge spots are still inlaid,
/// counted down clockwise from the top; the others are worn off.
class ChipPainter extends CustomPainter {
  final Color body;
  final Color inlay;
  final Color spot;
  final int spots;
  final double remaining;

  const ChipPainter({
    required this.body,
    required this.inlay,
    this.spot = Felt.bone,
    this.spots = 8,
    this.remaining = 1,
  });

  /// Share of the chip's diameter taken by its inlay.
  static const inlayShare = 0.84;

  static Color inlayOf(Color body) =>
      Color.alphaBlend(const Color(0xBF061316), body);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final c = size.center(Offset.zero);

    canvas.drawCircle(
      c + Offset(0, r * 0.035),
      r,
      Paint()
        ..color = const Color(0x73000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.05),
    );
    canvas.drawCircle(c, r, Paint()..color = body);

    final depth = r * 0.12;
    final ring = Rect.fromCircle(center: c, radius: r - depth / 2);
    final step = 2 * pi / spots;
    final sweep = step * (spots > 12 ? 0.62 : 0.5);
    final lit = Paint()
      ..color = spot
      ..style = PaintingStyle.stroke
      ..strokeWidth = depth;
    final worn = Paint()
      ..color = Color.alphaBlend(const Color(0x59061316), body)
      ..style = PaintingStyle.stroke
      ..strokeWidth = depth;
    final spent = (1 - remaining).clamp(0.0, 1.0) * spots;
    for (var i = 0; i < spots; i++) {
      final start = -pi / 2 + i * step + (step - sweep) / 2;
      final gone = (spent - i).clamp(0.0, 1.0) * sweep;
      if (gone > 0) canvas.drawArc(ring, start, gone, false, worn);
      if (gone < sweep) {
        canvas.drawArc(ring, start + gone, sweep - gone, false, lit);
      }
    }

    canvas.drawCircle(c, r * inlayShare, Paint()..color = inlay);
    canvas.drawCircle(
      c,
      r * (inlayShare - 0.025),
      Paint()
        ..color = body
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.012,
    );
  }

  @override
  bool shouldRepaint(ChipPainter old) =>
      body != old.body ||
      inlay != old.inlay ||
      spot != old.spot ||
      spots != old.spots ||
      remaining != old.remaining;
}

/// A small chip standing for one level, with the level number on it.
class LevelChip extends StatelessWidget {
  final int index;
  final BlindLevel level;
  final double size;

  const LevelChip({
    super.key,
    required this.index,
    required this.level,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final body = Felt.chipFor(index, isBreak: level.isBreak);
    return CustomPaint(
      size: Size.square(size),
      painter: ChipPainter(body: body, inlay: ChipPainter.inlayOf(body)),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: level.isBreak
              ? Icon(Icons.coffee, size: size * 0.36, color: Felt.bone)
              : Text('${index + 1}', style: FeltType.display(size * 0.42)),
        ),
      ),
    );
  }
}

/// The structure as a stack of chips seen from the side: one chip per level,
/// as thick as the level is long, the first one on top.
class LevelStack extends StatelessWidget {
  final List<BlindLevel> levels;

  const LevelStack({super.key, required this.levels});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _StackPainter([
            for (final (i, l) in levels.indexed)
              (Felt.chipFor(i, isBreak: l.isBreak), l.durationMinutes),
          ]),
        ),
      );
}

class _StackPainter extends CustomPainter {
  final List<(Color, int)> chips;

  _StackPainter(this.chips);

  @override
  void paint(Canvas canvas, Size size) {
    final total = chips.fold(0, (sum, c) => sum + c.$2);
    if (total == 0) return;
    final perMinute = min(1.5, size.height / total);
    final width = min(size.width, 190.0);
    final left = (size.width - width) / 2;

    canvas.drawOval(
      Rect.fromLTWH(left - 6, size.height - 9, width + 12, 18),
      Paint()
        ..color = const Color(0x80000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    var y = size.height - total * perMinute;
    for (final (i, (color, minutes)) in chips.indexed) {
      final h = minutes * perMinute;
      // Hand-stacked: chips are never exactly in line.
      final x = left + const [0.0, 5.0, -3.0, 2.0, -5.0, 3.0][i % 6];
      final gap = min(1.5, h * 0.2);
      final chip = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, width, h - gap),
        Radius.circular(min(4, h / 3)),
      );
      canvas.save();
      canvas.clipRRect(chip);
      canvas.drawRRect(chip, Paint()..color = color);
      final spot = Paint()..color = Felt.bone;
      for (final (at, w) in const [(0.05, 0.1), (0.4, 0.2), (0.85, 0.1)]) {
        canvas.drawRect(Rect.fromLTWH(x + width * at, y, width * w, h), spot);
      }
      canvas.restore();
      y += h;
    }
  }

  @override
  bool shouldRepaint(_StackPainter old) => true;
}
