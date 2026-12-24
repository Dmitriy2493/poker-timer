import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/felt_theme.dart';

/// The table seen from above: a dark rail around the felt, and its
/// stitching. Painted once; content on top repaints on its own.
class TableSurface extends StatelessWidget {
  final Widget child;

  const TableSurface({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Felt.rail,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(
            child: CustomPaint(painter: _TablePainter(), isComplex: true),
          ),
          RepaintBoundary(child: child),
        ],
      ),
    );
  }
}

class _TablePainter extends CustomPainter {
  const _TablePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..color = Felt.rail);

    final felt = RRect.fromRectAndRadius(bounds.deflate(14), const Radius.circular(96));
    canvas.save();
    canvas.clipRRect(felt);
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const RadialGradient(
          radius: 0.95,
          colors: [Felt.center, Felt.edge],
          stops: [0, 1],
        ).createShader(bounds),
    );

    // Fibres of the cloth: short strokes, half lighter and half darker.
    final random = Random(22);
    for (final color in const [Color(0x0AFFFFFF), Color(0x17000000)]) {
      final path = Path();
      for (var i = 0; i < size.width * size.height / 300; i++) {
        final x = random.nextDouble() * size.width;
        final y = random.nextDouble() * size.height;
        final a = random.nextDouble() * pi;
        path
          ..moveTo(x, y)
          ..lineTo(x + cos(a) * 3.5, y + sin(a) * 3.5);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    // The rail stands above the cloth and shades its edge.
    canvas.drawRRect(
      felt,
      Paint()
        ..color = const Color(0x99000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.restore();

    canvas.drawRRect(
      felt,
      Paint()
        ..color = Felt.railEdge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawRRect(
      felt.deflate(9),
      Paint()
        ..color = Felt.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_TablePainter oldDelegate) => false;
}
