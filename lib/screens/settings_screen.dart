import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/tournament_provider.dart';
import '../theme/felt_theme.dart';
import '../widgets/big_switch.dart';
import '../widgets/table_controls.dart';
import '../widgets/table_surface.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _warningTimes = {30: '30s', 60: '60s', 120: '2m', 180: '3m', 300: '5m'};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TableSurface(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              children: [
                TableBar(
                  leading: TableButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  title: 'Settings',
                  trailing: const SizedBox(width: 76),
                ),
                Expanded(
                  child: Consumer2<SettingsProvider, TournamentProvider>(
                    builder: (context, settings, tournament, _) => SingleChildScrollView(
                      child: _buildSections(settings, tournament),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Version 1.0.0',
                    style: FeltType.text(26, color: Felt.boneMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSections(SettingsProvider settings, TournamentProvider tournament) {
    return Column(
      children: [
        _Section('Timer', [
          _SwitchRow(
            icon: Icons.screen_lock_portrait,
            title: 'Keep Screen Awake',
            value: settings.keepAwake,
            onChanged: settings.setKeepAwake,
          ),
          _Row(
            icon: Icons.timer_outlined,
            title: 'Warning Time',
            trailing: Row(
              children: [
                for (final MapEntry(key: seconds, value: label) in _warningTimes.entries)
                  _Choice(
                    label: label,
                    selected: settings.warningSeconds == seconds,
                    onTap: () {
                      settings.setWarningSeconds(seconds);
                      tournament.updateWarningSeconds(seconds);
                    },
                  ),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 24),
        _Section('Alerts', [
          _SwitchRow(
            icon: Icons.theater_comedy,
            title: 'Animations',
            value: settings.animationsEnabled,
            onChanged: settings.setAnimationsEnabled,
          ),
          _SwitchRow(
            icon: Icons.volume_up,
            title: 'Sound',
            value: settings.soundEnabled,
            onChanged: (v) {
              settings.setSoundEnabled(v);
              tournament.setSoundEnabled(v);
            },
          ),
          _SwitchRow(
            icon: Icons.vibration,
            title: 'Vibration',
            value: settings.vibrationEnabled,
            onChanged: (v) {
              settings.setVibrationEnabled(v);
              tournament.setVibrationEnabled(v);
            },
          ),
        ]),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section(this.title, this.children);

  @override
  Widget build(BuildContext context) {
    return TablePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 16, 32, 10),
            child: Text(title, style: FeltType.text(30, color: Felt.boneMuted)),
          ),
          for (final child in children) ...[
            const Divider(height: 1.5, thickness: 1.5, color: Felt.line),
            child,
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget trailing;

  const _Row({required this.icon, required this.title, required this.trailing});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Row(
          children: [
            Icon(icon, size: 44, color: Felt.boneMuted),
            const SizedBox(width: 28),
            Expanded(child: Text(title, style: FeltType.display(40))),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: _Row(
          icon: icon,
          title: title,
          trailing: BigSwitch(value: value, onChanged: onChanged),
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Choice({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? Felt.bone : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 112,
            height: 68,
            child: Center(
              child: Text(
                label,
                style: FeltType.text(30, color: selected ? Felt.ink : Felt.bone, weight: 600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
