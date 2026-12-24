import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tournament_provider.dart';
import '../models/structure.dart';
import '../models/blind_level.dart';
import '../utils/formatters.dart';
import '../widgets/level_edit_sheet.dart';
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

  Widget _buildStartScreen(BuildContext context, TournamentProvider provider) {
    final last = provider.lastStructure;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Poker Timer',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white54),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/poker_cards.png',
                width: 160,
                height: 130,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 280,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _showTournamentOptions(context, provider),
                  child: const Text(
                    'Start New Tournament',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              if (last != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: 280,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => provider.selectStructure(last),
                    child: Text(
                      'Continue: ${last.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showTournamentOptions(BuildContext context, TournamentProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Choose Tournament Type',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            ListTile(
              leading: const Icon(Icons.casino, color: Colors.white54),
              title: const Text('Standard Tournament', style: TextStyle(color: Colors.white)),
              subtitle: const Text('21-level predefined structure', style: TextStyle(color: Colors.white38)),
              trailing: const Icon(Icons.chevron_right, color: Colors.white24),
              onTap: () {
                Navigator.pop(ctx);
                _addDefaultStructure(context, provider);
              },
            ),
            const Divider(color: Colors.white12, height: 1, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.edit_note, color: Colors.white54),
              title: const Text('Custom Tournament', style: TextStyle(color: Colors.white)),
              subtitle: const Text('Create your own blind structure', style: TextStyle(color: Colors.white38)),
              trailing: const Icon(Icons.chevron_right, color: Colors.white24),
              onTap: () {
                Navigator.pop(ctx);
                _createCustomStructure(context, provider);
              },
            ),
            const SizedBox(height: 16),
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
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white70),
          onPressed: provider.deselectStructure,
        ),
        title: Text(
          structure.name,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white54),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: levels.length,
        separatorBuilder: (context, index) =>
            const Divider(color: Colors.white12, height: 1, indent: 20, endIndent: 20),
        itemBuilder: (context, index) {
          final level = levels[index];
          return InkWell(
            onTap: () => _editLevel(context, provider, structure, index),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          level.isBreak
                              ? level.label ?? 'Break'
                              : 'Blinds: ${formatChips(level.smallBlind)}/${formatChips(level.bigBlind)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Level: ${index + 1}',
                          style: const TextStyle(color: Colors.white38, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Time: ${level.durationMinutes}m',
                    style: const TextStyle(color: Colors.white54, fontSize: 16),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right, color: Colors.white24, size: 20),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.black,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TimerScreen()),
                  ),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Start', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.white38),
                tooltip: 'Delete Structure',
                onPressed: () => _confirmDelete(context, provider, structure),
              ),
              IconButton(
                icon: const Icon(Icons.add, color: Colors.white70, size: 28),
                tooltip: 'Add Level',
                onPressed: () => _addLevel(context, provider, structure),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editLevel(BuildContext context, TournamentProvider provider, Structure structure, int index) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => LevelEditSheet(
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
