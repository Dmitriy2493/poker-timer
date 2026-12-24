import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/blind_level.dart';
import '../models/structure.dart';
import '../providers/tournament_provider.dart';
import '../theme/felt_theme.dart';
import '../utils/formatters.dart';
import '../widgets/level_edit_sheet.dart';
import '../widgets/table_controls.dart';
import '../widgets/table_surface.dart';

class EditorScreen extends StatefulWidget {
  final Structure structure;
  final bool isNew;

  const EditorScreen({super.key, required this.structure, required this.isNew});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final TextEditingController _nameCtrl;
  late List<BlindLevel> _levels;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.structure.name);
    _levels = widget.structure.levels.map((l) => l.copyWith()).toList();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: tableTheme,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: TableSurface(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  TableBar(
                    leading: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    title: widget.isNew ? 'New Structure' : 'Edit Structure',
                    trailing: FilledButton(onPressed: _save, child: const Text('Save')),
                  ),
                  Row(
                    children: [
                      Text('Name', style: FeltType.text(30, color: Felt.boneMuted)),
                      const SizedBox(width: 24),
                      Expanded(
                        child: TextField(
                          controller: _nameCtrl,
                          cursorColor: Felt.bone,
                          cursorWidth: 3,
                          style: FeltType.text(30, weight: 600),
                          decoration: wellDecoration(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: TablePanel(
                      child: _levels.isEmpty
                          ? Center(
                              child: Text(
                                'No levels yet.\nTap + to add.',
                                textAlign: TextAlign.center,
                                style: FeltType.text(32, color: Felt.boneMuted),
                              ),
                            )
                          : _buildLevels(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_levels.length} levels, '
                          '${formatDuration(_levels.fold(0, (s, l) => s + l.durationMinutes))}',
                          style: FeltType.text(30, color: Felt.boneMuted),
                        ),
                      ),
                      TableButton(
                        icon: Icons.delete_outline,
                        tooltip: 'Delete Last Level',
                        size: 88,
                        onPressed: _levels.isNotEmpty
                            ? () => setState(() => _levels.removeLast())
                            : null,
                      ),
                      const SizedBox(width: 16),
                      TableButton(
                        icon: Icons.coffee,
                        tooltip: 'Add Break',
                        size: 88,
                        onPressed: _addBreak,
                      ),
                      const SizedBox(width: 16),
                      TableButton(
                        icon: Icons.add,
                        tooltip: 'Add Level',
                        size: 88,
                        primary: true,
                        onPressed: _addLevel,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLevels() {
    return ReorderableListView.builder(
      padding: EdgeInsets.zero,
      itemCount: _levels.length,
      proxyDecorator: (child, _, _) => Material(
        color: Felt.panel,
        child: child,
      ),
      onReorder: (oldIndex, newIndex) {
        setState(() {
          if (newIndex > oldIndex) newIndex--;
          final item = _levels.removeAt(oldIndex);
          _levels.insert(newIndex, item);
        });
      },
      itemBuilder: (context, index) {
        final level = _levels[index];
        return LevelRow(
          key: ObjectKey(level),
          index: index,
          level: level,
          onTap: () => _editLevel(index),
          trailing: ReorderableDragStartListener(
            index: index,
            child: const SizedBox(
              width: 96,
              height: 80,
              child: Icon(Icons.drag_handle, size: 40, color: Felt.boneFaint),
            ),
          ),
        );
      },
    );
  }

  void _addLevel() {
    final newLevel = BlindLevel.following(_levels);
    setState(() => _levels.add(newLevel));
    _editLevel(_levels.length - 1);
  }

  void _addBreak() {
    setState(() => _levels.add(
          BlindLevel(smallBlind: 0, bigBlind: 0, durationMinutes: 15, isBreak: true, label: 'Break'),
        ));
  }

  void _editLevel(int index) {
    showTableSheet(
      context,
      (_) => LevelEditSheet(
        level: _levels[index],
        onSave: (updated) {
          setState(() => _levels[index] = updated);
        },
      ),
    );
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a name')),
      );
      return;
    }
    if (_levels.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one level')),
      );
      return;
    }

    final updated = Structure(
      id: widget.structure.id,
      name: name,
      levels: _levels,
      createdAt: widget.structure.createdAt,
    );

    final provider = context.read<TournamentProvider>();
    if (widget.isNew) {
      provider.addStructure(updated);
      provider.selectStructure(updated);
    } else {
      provider.updateStructure(updated);
    }
    Navigator.pop(context);
  }
}
