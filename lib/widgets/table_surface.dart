import 'package:flutter/material.dart';

import '../theme/felt_theme.dart';

/// The patterned cloth filling the screen. It turns red on [warning].
class TableSurface extends StatelessWidget {
  final bool warning;
  final Widget child;

  const TableSurface({super.key, this.warning = false, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Felt.cloth,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/felt.jpg',
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                ),
                AnimatedContainer(
                  duration: MediaQuery.of(context).disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 700),
                  color: warning ? Felt.warning : Felt.warning.withValues(alpha: 0),
                ),
              ],
            ),
          ),
          RepaintBoundary(child: child),
        ],
      ),
    );
  }
}
