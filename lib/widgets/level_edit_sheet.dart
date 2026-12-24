import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/blind_level.dart';
import '../theme/felt_theme.dart';
import 'big_switch.dart';
import 'table_controls.dart';

class LevelEditSheet extends StatefulWidget {
  final BlindLevel level;
  final ValueChanged<BlindLevel> onSave;

  /// Shows a delete button when set.
  final VoidCallback? onDelete;

  const LevelEditSheet({
    super.key,
    required this.level,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<LevelEditSheet> createState() => _LevelEditSheetState();
}

class _LevelEditSheetState extends State<LevelEditSheet> {
  late TextEditingController _sbCtrl;
  late TextEditingController _bbCtrl;
  late TextEditingController _anteCtrl;
  late TextEditingController _durCtrl;
  late bool _isBreak;

  @override
  void initState() {
    super.initState();
    _isBreak = widget.level.isBreak;
    _sbCtrl = TextEditingController(text: widget.level.smallBlind.toString());
    _bbCtrl = TextEditingController(text: widget.level.bigBlind.toString());
    _anteCtrl = TextEditingController(text: widget.level.ante.toString());
    _durCtrl = TextEditingController(text: widget.level.durationMinutes.toString());
  }

  @override
  void dispose() {
    _sbCtrl.dispose();
    _bbCtrl.dispose();
    _anteCtrl.dispose();
    _durCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        40,
        28,
        40,
        MediaQuery.of(context).viewInsets.bottom + 36,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              Expanded(
                child: Text(
                  _isBreak ? 'Edit Break' : 'Edit Blinds',
                  textAlign: TextAlign.center,
                  style: FeltType.display(44),
                ),
              ),
              FilledButton(onPressed: _save, child: const Text('Save')),
            ],
          ),
          const SizedBox(height: 32),
          if (!_isBreak) ...[
            Row(
              children: [
                _buildField('Small Blind', _sbCtrl),
                const SizedBox(width: 24),
                _buildField('Big Blind', _bbCtrl),
                const SizedBox(width: 24),
                _buildField('Ante', _anteCtrl),
              ],
            ),
            const SizedBox(height: 28),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildField('Time (min)', _durCtrl),
              const SizedBox(width: 24),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 88,
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      const Icon(Icons.coffee, color: Felt.boneMuted),
                      const SizedBox(width: 18),
                      Expanded(child: Text('Break', style: FeltType.text(28))),
                      BigSwitch(
                        value: _isBreak,
                        onChanged: (v) => setState(() => _isBreak = v),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (widget.onDelete != null) ...[
            const SizedBox(height: 24),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Felt.danger, iconSize: 32),
              onPressed: () {
                widget.onDelete!();
                Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete Level'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildField(String label, TextEditingController ctrl) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: FeltType.text(24, color: Felt.boneMuted)),
          const SizedBox(height: 8),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            cursorColor: Felt.bone,
            cursorWidth: 3,
            style: FeltType.display(46),
            decoration: wellDecoration(),
          ),
        ],
      ),
    );
  }

  void _save() {
    final minutes = int.tryParse(_durCtrl.text) ?? 0;
    final updated = BlindLevel(
      smallBlind: int.tryParse(_sbCtrl.text) ?? 0,
      bigBlind: int.tryParse(_bbCtrl.text) ?? 0,
      ante: int.tryParse(_anteCtrl.text) ?? 0,
      durationMinutes: minutes > 0 ? minutes : widget.level.durationMinutes,
      isBreak: _isBreak,
      label: _isBreak ? (widget.level.label ?? 'Break') : null,
    );
    widget.onSave(updated);
    Navigator.pop(context);
  }
}
