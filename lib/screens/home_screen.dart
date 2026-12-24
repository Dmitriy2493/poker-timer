import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tournament_provider.dart';
import '../models/structure.dart';
import '../models/blind_level.dart';
import '../theme/felt_theme.dart';
import '../widgets/level_edit_sheet.dart';
import '../widgets/pocket_hand.dart';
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
    final last = provider.lastStructure;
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
                    const PocketHand(height: 360),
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
                              onPressed: () => _showTournamentOptions(context, provider),
                              child: const Text('Start New Tournament'),
                            ),
                          ),
                          if (last != null) ...[
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 84,
                              child: TextButton(
                                onPressed: () => provider.selectStructure(last),
                                style: TextButton.styleFrom(
                                  foregroundColor: Felt.bone,
                                  backgroundColor: Felt.well,
                                  textStyle: FeltType.text(28, weight: 600),
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  'Continue: ${last.name}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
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

  void _showTournamentOptions(BuildContext context, TournamentProvider provider) {
    showTableSheet(
      context,
      (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(40, 36, 40, 44),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Choose Tournament Type', style: FeltType.display(44)),
            const SizedBox(height: 32),
            _TypeTile(
              icon: Icons.casino,
              title: 'Standard Tournament',
              subtitle: '21-level predefined structure',
              onTap: () {
                Navigator.pop(ctx);
                _addDefaultStructure(context, provider);
              },
            ),
            const SizedBox(height: 16),
            _TypeTile(
              icon: Icons.edit_note,
              title: 'Custom Tournament',
              subtitle: 'Create your own blind structure',
              onTap: () {
                Navigator.pop(ctx);
                _createCustomStructure(context, provider);
              },
            ),
          ],
        ),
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
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const TimerScreen()),
                          ),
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
        onDelete: () {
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

  void _addDefaultStructure(BuildContext context, TournamentProvider provider) {
    final defaultStructure = Structure.defaultStructure();
    final structure = Structure(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: defaultStructure.name,
      levels: defaultStructure.levels,
      createdAt: DateTime.now(),
    );
    provider.addStructure(structure);
    provider.selectStructure(structure);
  }

  void _createCustomStructure(BuildContext context, TournamentProvider provider) {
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

class _TypeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TypeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Felt.well,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Row(
            children: [
              Icon(icon, size: 60, color: Felt.boneMuted),
              const SizedBox(width: 28),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: FeltType.display(40)),
                    Text(subtitle, style: FeltType.text(26, color: Felt.boneMuted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 44, color: Felt.boneFaint),
            ],
          ),
        ),
      ),
    );
  }
}
