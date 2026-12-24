import 'package:flutter/material.dart';

import '../models/blind_level.dart';
import '../theme/felt_theme.dart';
import '../utils/formatters.dart';

/// "300 / 600", or the name of a break.
String levelLabel(BlindLevel level) => level.isBreak
    ? level.label ?? 'Break'
    : '${formatChips(level.smallBlind)} / ${formatChips(level.bigBlind)}';

/// Length of the level, and the ante when there is one.
String levelDetails(BlindLevel level) {
  final ante = !level.isBreak && level.ante > 0 ? ' · ante ${formatChips(level.ante)}' : '';
  return '${level.durationMinutes} min$ante';
}

/// A round button on the table. The [primary] one is filled.
class TableButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  /// Defaults to half of [size].
  final double? iconSize;
  final bool primary;

  const TableButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 76,
    this.iconSize,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon),
      iconSize: iconSize ?? size * 0.5,
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        padding: EdgeInsets.zero,
        backgroundColor: primary ? Felt.bone : const Color(0x38000000),
        foregroundColor: primary ? Felt.ink : Felt.bone,
        disabledBackgroundColor: const Color(0x1F000000),
        disabledForegroundColor: Felt.bone.withValues(alpha: 0.25),
        side: primary && onPressed != null
            ? null
            : BorderSide(
                color: onPressed == null ? const Color(0x1AE6DAC3) : Felt.line,
                width: 2,
              ),
      ),
      onPressed: onPressed,
    );
  }
}

/// Shows a sheet lying on the lower part of the table, in reach of the hands.
Future<void> showTableSheet(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Felt.panel,
    barrierColor: const Color(0x99000000),
    constraints: const BoxConstraints(maxWidth: 860),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      side: BorderSide(color: Felt.line, width: 2),
      borderRadius: BorderRadius.vertical(top: Radius.circular(48)),
    ),
    builder: (ctx) => Theme(data: tableTheme, child: Builder(builder: builder)),
  );
}

InputDecoration wellDecoration() => InputDecoration(
      filled: true,
      fillColor: Felt.well,
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Felt.line, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Felt.bone, width: 3),
      ),
    );
