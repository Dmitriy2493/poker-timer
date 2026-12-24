import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/blind_level.dart';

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
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
              ),
              Expanded(
                child: Text(
                  _isBreak ? 'Edit Break' : 'Edit Blinds',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _save,
                child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          _buildField('Time (min)', _durCtrl),
          const Divider(color: Colors.white12),

          // Break toggle
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Break', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
                Switch(
                  value: _isBreak,
                  onChanged: (v) => setState(() => _isBreak = v),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white12),

          if (!_isBreak) ...[
            _buildField('Small Blind', _sbCtrl),
            const Divider(color: Colors.white12),
            _buildField('Big Blind', _bbCtrl),
            const Divider(color: Colors.white12),
            _buildField('Ante', _anteCtrl),
            const Divider(color: Colors.white12),
          ],

          if (widget.onDelete != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  widget.onDelete!();
                  Navigator.pop(context);
                },
                child: const Text('Delete Level', style: TextStyle(color: Colors.red)),
              ),
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildField(String label, TextEditingController ctrl) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 16)),
          ),
          SizedBox(
            width: 100,
            child: TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              textAlign: TextAlign.right,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.1),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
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
