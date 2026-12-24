import 'package:flutter/material.dart';

import '../theme/felt_theme.dart';

/// The house hand: the two of spades and the two of hearts, dealt face up.
class PairOfTwos extends StatelessWidget {
  final double height;

  const PairOfTwos({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    final card = Size(height * 0.7, height);
    // Dealt one after the other from below, each turning into its place.
    Widget dealt(double time, double delay, bool hearts, double dx, double angle) {
      final t = Interval(delay, delay + 0.7, curve: Curves.easeOutCubic).transform(time);
      return Transform.translate(
        offset: Offset(dx, (1 - t) * height * 1.8),
        child: Transform.rotate(
          angle: angle + (1 - t) * 0.9,
          child: CustomPaint(size: card, painter: _TwoPainter(hearts: hearts)),
        ),
      );
    }

    return Semantics(
      label: 'Two of spades and two of hearts',
      image: true,
      child: RepaintBoundary(
        child: SizedBox(
          width: height * 1.6,
          height: height * 1.12,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: MediaQuery.of(context).disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 900),
            builder: (_, t, _) => Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                dealt(t, 0, false, -height * 0.38, -0.12),
                dealt(t, 0.3, true, height * 0.33, 0.08),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TwoPainter extends CustomPainter {
  final bool hearts;

  const _TwoPainter({required this.hearts});

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final card = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(h * 0.06));
    canvas.drawRRect(
      card.shift(Offset(0, h * 0.02)),
      Paint()
        ..color = const Color(0x80000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.03),
    );
    canvas.drawRRect(card, Paint()..color = Felt.card);

    final color = hearts ? Felt.cardRed : Felt.ink;
    final two = TextPainter(
      text: TextSpan(text: '2', style: FeltType.display(h * 0.5, color: color, weight: 760)),
      textDirection: TextDirection.ltr,
    )..layout();
    two.paint(canvas, Offset(h * 0.07, 0));
    two.dispose();

    final pip = h * 0.4;
    canvas.save();
    canvas.translate(size.width - pip - h * 0.06, h - pip - h * 0.06);
    canvas.scale(pip);
    canvas.drawPath(hearts ? _heart() : _spade(), Paint()..color = color);
    canvas.restore();
  }

  // Both suits are drawn in a unit square.
  static Path _heart() => Path()
    ..moveTo(0.5, 0.95)
    ..cubicTo(0.24, 0.72, 0.02, 0.54, 0.02, 0.31)
    ..cubicTo(0.02, 0.15, 0.14, 0.05, 0.27, 0.05)
    ..cubicTo(0.38, 0.05, 0.47, 0.12, 0.5, 0.23)
    ..cubicTo(0.53, 0.12, 0.62, 0.05, 0.73, 0.05)
    ..cubicTo(0.86, 0.05, 0.98, 0.15, 0.98, 0.31)
    ..cubicTo(0.98, 0.54, 0.76, 0.72, 0.5, 0.95)
    ..close();

  static Path _spade() => Path()
    ..moveTo(0.5, 0.02)
    ..cubicTo(0.38, 0.22, 0.03, 0.36, 0.03, 0.6)
    ..cubicTo(0.03, 0.75, 0.14, 0.82, 0.25, 0.82)
    ..cubicTo(0.35, 0.82, 0.43, 0.77, 0.47, 0.69)
    ..quadraticBezierTo(0.46, 0.89, 0.33, 0.98)
    ..lineTo(0.67, 0.98)
    ..quadraticBezierTo(0.54, 0.89, 0.53, 0.69)
    ..cubicTo(0.57, 0.77, 0.65, 0.82, 0.75, 0.82)
    ..cubicTo(0.86, 0.82, 0.97, 0.75, 0.97, 0.6)
    ..cubicTo(0.97, 0.36, 0.62, 0.22, 0.5, 0.02)
    ..close();

  @override
  bool shouldRepaint(_TwoPainter old) => hearts != old.hearts;
}

