import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/felt_theme.dart';
import 'poker_chip.dart';

enum Suit { spades, hearts, diamonds, clubs }

typedef PlayingCard = (String rank, Suit suit);

/// A starting hand and what players call it.
class Hand {
  final PlayingCard first;
  final PlayingCard second;
  final String nickname;

  const Hand(this.first, this.second, this.nickname);

  /// The first one is the house hand, shown at every launch.
  static const all = [
    Hand(('2', Suit.spades), ('2', Suit.hearts), 'Ducks'),
    Hand(('A', Suit.spades), ('A', Suit.diamonds), 'Pocket Rockets'),
    Hand(('A', Suit.hearts), ('K', Suit.spades), 'Big Slick'),
    Hand(('7', Suit.clubs), ('2', Suit.diamonds), 'The Worst Hand'),
    Hand(('K', Suit.clubs), ('K', Suit.hearts), 'Cowboys'),
    Hand(('8', Suit.spades), ('8', Suit.diamonds), 'Snowmen'),
    Hand(('Q', Suit.hearts), ('Q', Suit.clubs), 'Ladies'),
    Hand(('10', Suit.spades), ('2', Suit.spades), 'The Brunson'),
    Hand(('J', Suit.spades), ('J', Suit.hearts), 'Fishhooks'),
    Hand(('A', Suit.clubs), ('8', Suit.spades), "Dead Man's Hand"),
    Hand(('5', Suit.hearts), ('5', Suit.clubs), 'Speed Limit'),
    Hand(('K', Suit.diamonds), ('9', Suit.clubs), 'Canine'),
  ];
}

/// Two cards on the table with a few chips. A tap turns them into another hand.
class PocketHand extends StatefulWidget {
  final double height;

  const PocketHand({super.key, required this.height});

  @override
  State<PocketHand> createState() => _PocketHandState();
}

class _PocketHandState extends State<PocketHand> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: 1,
  );
  final _random = Random();
  Hand _hand = Hand.all.first;
  Hand _previous = Hand.all.first;

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void _deal() {
    final others = [for (final h in Hand.all) if (h != _hand) h];
    setState(() {
      _previous = _hand;
      _hand = others[_random.nextInt(others.length)];
    });
    if (MediaQuery.of(context).disableAnimations) return;
    _turn.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    return Semantics(
      button: true,
      label: 'Deal another hand',
      value: _hand.nickname,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _deal,
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: h * 1.6,
                  height: h * 1.12,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: MediaQuery.of(context).disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 650),
                    curve: Curves.easeOutCubic,
                    builder: (_, dealt, _) => AnimatedBuilder(
                      animation: _turn,
                      builder: (_, _) => Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          _card(dealt, _previous.first, _hand.first, 0, -h * 0.38, -0.12),
                          _card(dealt, _previous.second, _hand.second, 0.25, h * 0.32, 0.08),
                          _chip(h * 0.27, Offset(-h * 0.13, h * 0.55), Felt.cardRed,
                              const Color(0xFF7D1B10)),
                          _chip(h * 0.27, Offset(h * 0.1, h * 0.52), Felt.chipBlack,
                              const Color(0xFF0C120D)),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: h * 0.16),
                Text(_hand.nickname, style: FeltType.display(h * 0.12)),
                Text(
                  'Tap for another hand',
                  style: FeltType.text(h * 0.06, color: Felt.boneMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The old card is turned until it is seen edge-on, then the new one appears.
  Widget _card(double dealt, PlayingCard from, PlayingCard to, double delay, double dx,
      double angle) {
    final h = widget.height;
    final t = Interval(delay, delay + 0.75, curve: Curves.easeInOut).transform(_turn.value);
    return Transform.translate(
      offset: Offset(dx * dealt, (1 - dealt) * h * 0.5),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.rotationZ(angle * dealt)
          ..scaleByDouble((1 - 2 * t).abs(), 1, 1, 1),
        child: CustomPaint(
          size: Size(h * 0.7, h),
          painter: _CardPainter(t < 0.5 ? from : to),
        ),
      ),
    );
  }

  Widget _chip(double size, Offset offset, Color body, Color inlay) => Transform.translate(
        offset: offset,
        child: CustomPaint(
          size: Size.square(size),
          painter: ChipPainter(body: body, inlay: inlay),
        ),
      );
}

class _CardPainter extends CustomPainter {
  final PlayingCard card;

  const _CardPainter(this.card);

  @override
  void paint(Canvas canvas, Size size) {
    final (rank, suit) = card;
    final h = size.height;
    final outline = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(h * 0.06));
    canvas.drawRRect(
      outline.shift(Offset(0, h * 0.02)),
      Paint()
        ..color = const Color(0x80000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.03),
    );
    canvas.drawRRect(outline, Paint()..color = Felt.card);

    final red = suit == Suit.hearts || suit == Suit.diamonds;
    final color = red ? Felt.cardRed : Felt.ink;
    final text = TextPainter(
      text: TextSpan(text: rank, style: FeltType.display(h * 0.5, color: color, weight: 760)),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, Offset(h * 0.07, 0));
    text.dispose();

    final pip = h * 0.4;
    canvas.save();
    canvas.translate(size.width - pip - h * 0.06, h - pip - h * 0.06);
    canvas.scale(pip);
    canvas.drawPath(
      switch (suit) {
        Suit.spades => _spade(),
        Suit.hearts => _heart(),
        Suit.diamonds => _diamond(),
        Suit.clubs => _club(),
      },
      Paint()..color = color,
    );
    canvas.restore();
  }

  // Suits are drawn in a unit square.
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

  static Path _diamond() => Path()
    ..moveTo(0.5, 0.02)
    ..quadraticBezierTo(0.64, 0.28, 0.88, 0.5)
    ..quadraticBezierTo(0.64, 0.72, 0.5, 0.98)
    ..quadraticBezierTo(0.36, 0.72, 0.12, 0.5)
    ..quadraticBezierTo(0.36, 0.28, 0.5, 0.02)
    ..close();

  static Path _club() => Path()
    ..addOval(Rect.fromCircle(center: const Offset(0.5, 0.26), radius: 0.23))
    ..addOval(Rect.fromCircle(center: const Offset(0.26, 0.6), radius: 0.23))
    ..addOval(Rect.fromCircle(center: const Offset(0.74, 0.6), radius: 0.23))
    ..addPath(
      Path()
        ..moveTo(0.42, 0.4)
        ..lineTo(0.58, 0.4)
        ..lineTo(0.54, 0.66)
        ..quadraticBezierTo(0.55, 0.88, 0.67, 0.98)
        ..lineTo(0.33, 0.98)
        ..quadraticBezierTo(0.45, 0.88, 0.46, 0.66)
        ..close(),
      Offset.zero,
    );

  @override
  bool shouldRepaint(_CardPainter old) => card != old.card;
}
