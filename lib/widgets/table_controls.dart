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
        backgroundColor: primary ? Felt.bone : const Color(0x59001503),
        foregroundColor: primary ? Felt.ink : Felt.bone,
        disabledBackgroundColor: const Color(0x33001503),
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

/// The heading of a screen: what is in reach on both sides, and the title.
class TableBar extends StatelessWidget {
  final Widget leading;
  final String title;
  final Widget trailing;

  const TableBar({
    super.key,
    required this.leading,
    required this.title,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 112,
      child: NavigationToolbar(
        leading: Center(widthFactor: 1, child: leading),
        middle: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: FeltType.display(52),
        ),
        trailing: trailing,
      ),
    );
  }
}

/// One level in a list: its blinds and number, and how long it takes.
class LevelRow extends StatelessWidget {
  final int index;
  final BlindLevel level;
  final VoidCallback onTap;
  final Widget trailing;

  const LevelRow({
    super.key,
    required this.index,
    required this.level,
    required this.onTap,
    this.trailing = const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Icon(Icons.chevron_right, size: 40, color: Felt.boneFaint),
    ),
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 80,
        padding: const EdgeInsets.only(left: 32),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Felt.line, width: 1.5)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 170,
              child: Text(
                'Level ${index + 1}',
                style: FeltType.text(30, color: Felt.boneMuted),
              ),
            ),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(levelLabel(level), maxLines: 1, style: FeltType.display(46)),
              ),
            ),
            const SizedBox(width: 16),
            Text(levelDetails(level), style: FeltType.text(30, color: Felt.boneMuted)),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// A darker area of the cloth on which lists are readable.
class TablePanel extends StatelessWidget {
  final Widget child;

  const TablePanel({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xB8001A05),
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
}
