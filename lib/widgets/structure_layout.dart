import 'package:flutter/material.dart';

import '../models/blind_level.dart';
import '../theme/felt_theme.dart';
import '../utils/formatters.dart';
import 'poker_chip.dart';
import 'table_surface.dart';

/// The two-part layout of the levels and editor screens: a narrow side with the
/// structure as a whole and the actions within reach, and the levels.
class StructureLayout extends StatelessWidget {
  final Widget title;
  final List<BlindLevel> levels;
  final Widget actions;
  final Widget body;

  const StructureLayout({
    super.key,
    required this.title,
    required this.levels,
    required this.actions,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final minutes = levels.fold(0, (sum, l) => sum + l.durationMinutes);
    return TableSurface(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 72),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 336,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 60),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      title,
                      const SizedBox(height: 10),
                      Text(
                        '${levels.length} levels · ${formatDuration(minutes)}',
                        style: FeltType.text(26, color: Felt.boneMuted),
                      ),
                      const SizedBox(height: 28),
                      Expanded(child: LevelStack(levels: levels)),
                      const SizedBox(height: 32),
                      actions,
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 56),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}
