import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/blind_level.dart';
import '../models/structure.dart';
import '../providers/tournament_provider.dart';
import '../theme/felt_theme.dart';
import '../widgets/level_edit_sheet.dart';
import '../widgets/poker_chip.dart';
import '../widgets/table_controls.dart';
import '../widgets/structure_layout.dart';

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
        body: StructureLayout(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isNew ? 'New Structure' : 'Edit Structure',
                style: FeltType.display(52),
              ),
              const SizedBox(height: 20),
              Text('Name', style: FeltType.text(24, color: Felt.boneMuted)),
              const SizedBox(height: 8),
              TextField(
                controller: _nameCtrl,
                cursorColor: Felt.bone,
                cursorWidth: 3,
                style: FeltType.text(28, weight: 600),
                decoration: wellDecoration(),
              ),
              const SizedBox(height: 8),
            ],
          ),
          levels: _levels,
          actions: Row(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SizedBox(
                  height: 88,
                  child: FilledButton(onPressed: _save, child: const Text('Save')),
                ),
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.only(top: 40, bottom: 60),
            child: Column(
              children: [
                Expanded(
                  child: _levels.isEmpty
                      ? Center(
                          child: Text(
                            'No levels yet.\nTap + to add.',
                            textAlign: TextAlign.center,
                            style: FeltType.text(30, color: Felt.boneMuted),
                          ),
                        )
                      : _buildLevels(),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TableButton(
                      icon: Icons.delete_outline,
                      tooltip: 'Delete Last Level',
                      onPressed: _levels.isNotEmpty
                          ? () => setState(() => _levels.removeLast())
                          : null,
                    ),
                    const SizedBox(width: 20),
                    TableButton(
                      icon: Icons.coffee,
                      tooltip: 'Add Break',
                      onPressed: _addBreak,
                    ),
                    const SizedBox(width: 20),
                    TableButton(
                      icon: Icons.add,
                      tooltip: 'Add Level',
                      size: 88,
                      primary: true,
                      onPressed: _addLevel,
                    ),
                  ],
                ),
              ],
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
        borderRadius: BorderRadius.circular(46),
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
        return InkWell(
          key: ObjectKey(level),
          borderRadius: BorderRadius.circular(46),
          onTap: () => _editLevel(index),
          child: SizedBox(
            height: 92,
            child: Row(
              children: [
                const SizedBox(width: 10),
                LevelChip(index: index, level: level, size: 72),
                const SizedBox(width: 24),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(levelLabel(level), maxLines: 1, style: FeltType.display(44)),
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  levelDetails(level),
                  style: FeltType.text(26, color: Felt.boneMuted),
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: const SizedBox(
                    width: 84,
                    height: 92,
                    child: Icon(Icons.drag_handle, size: 38, color: Felt.boneFaint),
                  ),
                ),
              ],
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
