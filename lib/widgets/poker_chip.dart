import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/felt_theme.dart';

/// Paints a poker chip from above.
class ChipPainter extends CustomPainter {
  final Color body;
  final Color inlay;
  final Color spot;

  const ChipPainter({required this.body, required this.inlay, this.spot = Felt.bone});

  static const _spots = 8;

  /// Share of the chip's diameter taken by its inlay.
  static const inlayShare = 0.78;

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

    final depth = r * 0.17;
    final ring = Rect.fromCircle(center: c, radius: r - depth / 2);
    const step = 2 * pi / _spots;
    final spots = Paint()
      ..color = spot
      ..style = PaintingStyle.stroke
      ..strokeWidth = depth;
    for (var i = 0; i < _spots; i++) {
      canvas.drawArc(ring, (i - 0.25) * step, step / 2, false, spots);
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
      body != old.body || inlay != old.inlay || spot != old.spot;
}

/// The main button of the table, a poker chip.
class ChipButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final double size;
  final VoidCallback? onPressed;

  const ChipButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.size,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: CustomPaint(
        painter: const ChipPainter(body: Felt.cardRed, inlay: Color(0xFF7D1B10)),
        child: IconButton(
          tooltip: tooltip,
          icon: Icon(icon),
          iconSize: size * 0.56,
          style: IconButton.styleFrom(
            fixedSize: Size.square(size),
            padding: EdgeInsets.zero,
            foregroundColor: Felt.bone,
            disabledForegroundColor: Felt.bone,
          ),
          onPressed: onPressed,
        ),
      ),
    );
  }
}
