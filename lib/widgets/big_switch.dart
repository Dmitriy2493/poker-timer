import 'package:flutter/material.dart';

/// A Material switch enlarged to be used, and read, on a big panel.
class BigSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const BigSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 96,
        height: 68,
        child: FittedBox(child: Switch(value: value, onChanged: onChanged)),
      );
}
