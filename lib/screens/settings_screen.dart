import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/tournament_provider.dart';
import '../theme/felt_theme.dart';
import '../widgets/big_switch.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _warningTimes = {30: '30s', 60: '60s', 120: '2m', 180: '3m', 300: '5m'};

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1136),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Settings', style: FeltType.display(64, color: colors.onSurface)),
                  const SizedBox(height: 28),
                  Expanded(
                    child: Consumer2<SettingsProvider, TournamentProvider>(
                      builder: (context, settings, tournament, _) => SingleChildScrollView(
                        child: _buildSections(settings, tournament),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Back'),
                      ),
                      const Spacer(),
                      Text(
                        'Version 1.0.0',
                        style: FeltType.text(22, color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSections(SettingsProvider settings, TournamentProvider tournament) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              _Section('Timer', [
                _SwitchRow(
                  icon: Icons.screen_lock_portrait,
                  title: 'Keep Screen Awake',
                  subtitle: 'Prevent screen from sleeping during timer',
                  value: settings.keepAwake,
                  onChanged: settings.setKeepAwake,
                ),
                _Row(
                  icon: Icons.timer_outlined,
                  title: 'Warning Time',
                  subtitle: 'Alert at ${settings.warningSeconds} seconds remaining',
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Row(
                    children: [
                      for (final MapEntry(key: seconds, value: label) in _warningTimes.entries)
                        Expanded(
                          child: _Choice(
                            label: label,
                            selected: settings.warningSeconds == seconds,
                            onTap: () {
                              settings.setWarningSeconds(seconds);
                              tournament.updateWarningSeconds(seconds);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ]),
            ],
          ),
        ),
        const SizedBox(width: 32),
        Expanded(
          child: Column(
            children: [
              _Section('Alerts', [
                _SwitchRow(
                  icon: Icons.volume_up,
                  title: 'Sound',
                  subtitle: 'Play sounds at level end and warning',
                  value: settings.soundEnabled,
                  onChanged: (v) {
                    settings.setSoundEnabled(v);
                    tournament.setSoundEnabled(v);
                  },
                ),
                _SwitchRow(
                  icon: Icons.vibration,
                  title: 'Vibration',
                  subtitle: 'Vibrate at level transitions',
                  value: settings.vibrationEnabled,
                  onChanged: (v) {
                    settings.setVibrationEnabled(v);
                    tournament.setVibrationEnabled(v);
                  },
                ),
              ]),
              _Section('Appearance', [
                _SwitchRow(
                  icon: Icons.dark_mode,
                  title: 'Dark Mode',
                  subtitle: 'For settings and dialogs; the table is always dark',
                  value: settings.darkMode,
                  onChanged: settings.setDarkMode,
                ),
              ]),
            ],
          ),
        ),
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
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, bottom: 8),
            child: Text(
              title,
              style: FeltType.text(22, color: colors.onSurfaceVariant, weight: 600),
            ),
          ),
          Material(
            color: colors.surfaceContainer,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const _Row({required this.icon, required this.title, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 96),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: colors.onSurfaceVariant),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: FeltType.text(26, color: colors.onSurface, weight: 600)),
                  if (subtitle != null)
                    Text(subtitle!, style: FeltType.text(19, color: colors.onSurfaceVariant)),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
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
          subtitle: subtitle,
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
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primary : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 68,
            child: Center(
              child: Text(
                label,
                style: FeltType.text(
                  26,
                  color: selected ? colors.onPrimary : colors.onSurface,
                  weight: 600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
