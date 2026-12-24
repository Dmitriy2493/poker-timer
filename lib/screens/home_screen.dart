import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tournament_provider.dart';
import '../models/structure.dart';
import '../models/blind_level.dart';
import '../theme/felt_theme.dart';
import '../widgets/level_edit_sheet.dart';
import '../widgets/pair_of_twos.dart';
import '../widgets/poker_chip.dart';
import '../widgets/table_controls.dart';
import '../widgets/structure_layout.dart';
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
                    const PairOfTwos(height: 370),
                    const SizedBox(width: 72),
                    SizedBox(
                      width: 460,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Poker Timer', style: FeltType.display(104, weight: 740)),
                          const SizedBox(height: 44),
                          SizedBox(
                            width: double.infinity,
                            height: 100,
                            child: FilledButton(
                              style: _primaryStyle,
                              onPressed: () => _showTournamentOptions(context, provider),
                              child: const Text('Start New Tournament'),
                            ),
                          ),
                          if (last != null) ...[
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              height: 84,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Felt.bone,
                                  textStyle: FeltType.text(26, weight: 600),
                                  side: const BorderSide(color: Felt.line, width: 2),
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: () => provider.selectStructure(last),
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
              Positioned(
                right: 72,
                bottom: 60,
                child: TableButton(
                  icon: Icons.settings,
                  tooltip: 'Settings',
                  onPressed: () => _openSettings(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _TypeCard(
                      picture: LevelStack(levels: Structure.defaultStructure().levels),
                      title: 'Standard Tournament',
                      subtitle: '21-level predefined structure',
                      onTap: () {
                        Navigator.pop(ctx);
                        _addDefaultStructure(context, provider);
                      },
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: _TypeCard(
                      picture: const Center(
                        child: Icon(Icons.edit_note, size: 110, color: Felt.boneMuted),
                      ),
                      title: 'Custom Tournament',
                      subtitle: 'Create your own blind structure',
                      onTap: () {
                        Navigator.pop(ctx);
                        _createCustomStructure(context, provider);
                      },
                    ),
                  ),
                ],
              ),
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
      body: StructureLayout(
        title: Text(
          structure.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: FeltType.display(52),
        ),
        levels: levels,
        actions: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              height: 100,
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
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TableButton(
                  icon: Icons.arrow_back,
                  tooltip: 'Back',
                  onPressed: provider.deselectStructure,
                ),
                TableButton(
                  icon: Icons.settings,
                  tooltip: 'Settings',
                  onPressed: () => _openSettings(context),
                ),
                TableButton(
                  icon: Icons.delete_outline,
                  tooltip: 'Delete Structure',
                  onPressed: () => _confirmDelete(context, provider, structure),
                ),
                TableButton(
                  icon: Icons.add,
                  tooltip: 'Add Level',
                  onPressed: () => _addLevel(context, provider, structure),
                ),
              ],
            ),
          ],
        ),
        body: GridView.builder(
          padding: const EdgeInsets.symmetric(vertical: 52),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisExtent: 88,
            crossAxisSpacing: 8,
          ),
          itemCount: levels.length,
          itemBuilder: (context, index) => _LevelTile(
            index: index,
            level: levels[index],
            onTap: () => _editLevel(context, provider, structure, index),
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

class _TypeCard extends StatelessWidget {
  final Widget picture;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TypeCard({
    required this.picture,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      side: const BorderSide(color: Felt.line, width: 2),
      borderRadius: BorderRadius.circular(32),
    );
    return Material(
      color: Felt.well,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 190, child: picture),
              const SizedBox(height: 28),
              Text(title, textAlign: TextAlign.center, style: FeltType.display(36)),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: FeltType.text(22, color: Felt.boneMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  final int index;
  final BlindLevel level;
  final VoidCallback onTap;

  const _LevelTile({required this.index, required this.level, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(44),
      onTap: onTap,
      child: Row(
        children: [
          const SizedBox(width: 8),
          LevelChip(index: index, level: level, size: 68),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(levelLabel(level), maxLines: 1, style: FeltType.display(38)),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    levelDetails(level),
                    maxLines: 1,
                    style: FeltType.text(22, color: Felt.boneMuted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
