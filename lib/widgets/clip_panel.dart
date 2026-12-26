import 'dart:async';

import 'package:flutter/material.dart';

import '../models/poker_clip.dart';
import '../theme/felt_theme.dart';
import 'poker_chip.dart';
import 'table_controls.dart';

/// The one chip on the table that opens the panel with all the clips, however
/// many there are.
class ClipPanelChip extends StatelessWidget {
  final double size;
  final VoidCallback onTap;

  const ClipPanelChip({super.key, required this.size, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: _PictureChip(
        size: size,
        color: const Color(0xFF23538F),
        picture: 'assets/thumbs/panel.webp',
      ),
    );
  }
}

/// A chip with a round picture in the middle.
class _PictureChip extends StatelessWidget {
  final double size;
  final Color color;
  final String picture;

  const _PictureChip({required this.size, required this.color, required this.picture});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: ChipPainter(body: color, inlay: Felt.bone),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Image.asset(
            picture,
            width: size * (ChipPainter.inlayShare - 0.04),
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

/// Lets the players choose a clip. Null if they did not.
Future<PokerClip?> showClipPanel(BuildContext context) =>
    showTableSheet<PokerClip>(context, (_) => const _ClipPanel());

class _ClipPanel extends StatefulWidget {
  const _ClipPanel();

  @override
  State<_ClipPanel> createState() => _ClipPanelState();
}

class _ClipPanelState extends State<_ClipPanel> {
  /// The panel covers the clock, so it does not stay open by itself.
  static const _patience = Duration(seconds: 8);

  static const _chip = 140.0;

  static const _colors = [
    Color(0xFF23538F),
    Color(0xFF2B2826),
    Color(0xFF6A3280),
    Color(0xFFC96A1B),
    Color(0xFF1C8C94),
    Color(0xFFC9A021),
    Color(0xFFB53C70),
    Color(0xFF6B7780),
    Color(0xFF7A4A2B),
  ];

  Timer? _closing;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  @override
  void dispose() {
    _closing?.cancel();
    super.dispose();
  }

  void _wait() {
    _closing?.cancel();
    _closing = Timer(_patience, _close);
  }

  void _close([PokerClip? clip]) {
    // A second tap may come while the panel is already on its way out.
    if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.pop(context, clip);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _wait(),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final clip in PokerClip.values)
                  GestureDetector(
                    key: ValueKey(clip),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _close(clip),
                    child: _PictureChip(
                      size: _chip,
                      color: _colors[clip.index % _colors.length],
                      picture: clip.thumbnail,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
