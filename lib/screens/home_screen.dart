import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tournament_provider.dart';
import '../models/structure.dart';
import '../models/blind_level.dart';
import '../theme/felt_theme.dart';
import '../widgets/level_edit_sheet.dart';
import '../widgets/pair_of_twos.dart';
import '../widgets/table_controls.dart';
import '../widgets/table_surface.dart';
import 'timer_screen.dart';
import 'editor_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<TournamentProvider>(
      builder: (context, provider, _) {
        final structure = provider.activeStructure;
        final levels = structure?.levels ?? [];
        final hasStructure = structure != null && levels.isNotEmpty;

        // If no active structure with levels, show the welcome/start screen
        if (!hasStructure) {
          return _buildStartScreen(context, provider);
        }

        // Show blind levels list
        return _buildLevelsScreen(context, provider, structure, levels);
      },
    );
  }

  void _openSettings(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SettingsScreen()),
      );

  Widget _buildStartScreen(BuildContext context, TournamentProvider provider) {
    // The untouched standard tournament is what the main button opens anyway.
    final last = provider.lastStructure;
    final canContinue = last != null && !last.isStandard;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: TableSurface(
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const PairOfTwos(height: 400),
                    const SizedBox(width: 48),
                    SizedBox(
                      width: 500,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Poker\nTimer',
                            style: FeltType.display(136, weight: 760).copyWith(height: 0.86),
                          ),
                          const SizedBox(height: 44),
                          SizedBox(
                            height: 100,
                            child: FilledButton(
                              style: _primaryStyle,
                              onPressed: () => _startStandard(provider),
                              child: const Text('Start New Tournament'),
                            ),
                          ),
                          if (canContinue) ...[
                            const SizedBox(height: 16),
                            _secondaryButton(
                              'Continue: ${last.name}',
                              filled: true,
                              onPressed: () => provider.selectStructure(last),
                            ),
                          ],
                          const SizedBox(height: 16),
                          _secondaryButton(
                            'Custom Tournament',
                            onPressed: () => _createCustomStructure(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(top: 18, right: 32, child: _settingsButton(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settingsButton(BuildContext context) => TableButton(
        icon: Icons.settings,
        tooltip: 'Settings',
        onPressed: () => _openSettings(context),
      );

  static final _primaryStyle = FilledButton.styleFrom(
    backgroundColor: Felt.bone,
    foregroundColor: Felt.ink,
    textStyle: FeltType.text(32, weight: 700),
    iconSize: 48,
    shape: const StadiumBorder(),
  );

  Widget _secondaryButton(
    String label, {
    bool filled = false,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 84,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: Felt.bone,
          backgroundColor: filled ? Felt.well : null,
          textStyle: FeltType.text(28, weight: 600),
          shape: const StadiumBorder(),
        ),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  Widget _buildLevelsScreen(
    BuildContext context,
    TournamentProvider provider,
    Structure structure,
    List<BlindLevel> levels,
  ) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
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
                    onPressed: provider.deselectStructure,
                  ),
                  title: structure.name,
                  trailing: _settingsButton(context),
                ),
                Expanded(
                  child: TablePanel(
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      itemCount: levels.length,
                      itemBuilder: (context, index) => LevelRow(
                        index: index,
                        level: levels[index],
                        onTap: () => _editLevel(context, provider, structure, index),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 96,
                        child: FilledButton.icon(
                          style: _primaryStyle,
                          onPressed: () {
                            provider.start();
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const TimerScreen()),
                            );
                          },
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Start'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    TableButton(
                      icon: Icons.delete_outline,
                      tooltip: 'Delete Structure',
                      size: 96,
                      onPressed: () => _confirmDelete(context, provider, structure),
                    ),
                    const SizedBox(width: 16),
                    TableButton(
                      icon: Icons.add,
                      tooltip: 'Add Level',
                      size: 96,
                      onPressed: () => _addLevel(context, provider, structure),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _editLevel(BuildContext context, TournamentProvider provider, Structure structure, int index) {
    showTableSheet(
      context,
      (_) => LevelEditSheet(
        level: structure.levels[index],
        onSave: (updated) {
          final newLevels = List.of(structure.levels);
          newLevels[index] = updated;
          final newStructure = Structure(
            id: structure.id,
            name: structure.name,
            levels: newLevels,
            createdAt: structure.createdAt,
          );
          provider.updateStructure(newStructure);
        },
        // A tournament needs at least one level.
        onDelete: structure.levels.length < 2
            ? null
            : () {
                final newLevels = List.of(structure.levels);
                newLevels.removeAt(index);
                final newStructure = Structure(
                  id: structure.id,
                  name: structure.name,
                  levels: newLevels,
                  createdAt: structure.createdAt,
                );
                provider.updateStructure(newStructure);
              },
      ),
    );
  }

  void _addLevel(BuildContext context, TournamentProvider provider, Structure structure) {
    final levels = structure.levels;
    final newLevel = BlindLevel.following(levels);
    final newLevels = List.of(levels)..add(newLevel);
    final newStructure = Structure(
      id: structure.id,
      name: structure.name,
      levels: newLevels,
      createdAt: structure.createdAt,
    );
    provider.updateStructure(newStructure);
  }

  void _confirmDelete(BuildContext context, TournamentProvider provider, Structure structure) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Structure'),
        content: Text('Delete "${structure.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              provider.deleteStructure(structure.id);
              Navigator.pop(ctx);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Opens the standard tournament, reusing a stored one that is unchanged.
  void _startStandard(TournamentProvider provider) {
    for (final stored in provider.structures) {
      if (stored.isStandard) {
        provider.selectStructure(stored);
        return;
      }
    }
    final standard = Structure.defaultStructure();
    final structure = Structure(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: standard.name,
      levels: standard.levels,
      createdAt: standard.createdAt,
    );
    provider.addStructure(structure);
    provider.selectStructure(structure);
  }

  void _createCustomStructure(BuildContext context) {
    final newStructure = Structure(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: 'Custom Tournament',
      createdAt: DateTime.now(),
      levels: [],
    );
    // Nothing is stored until the user saves, so cancelling leaves no empty entry
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditorScreen(structure: newStructure, isNew: true)),
    );
  }
}
