import 'package:material_ui/material_ui.dart';

import '../atoms/pos_button.dart';
import '../tokens/pos_colors.dart';
import 'form_dialog.dart';
import 'pos_dialog.dart';

/// Pilih jam format 24 jam, pasangan [showPosRangePicker]. Null bila dibatalkan.
Future<TimeOfDay?> showPosTimePicker(
  BuildContext context, {
  required String title,
  required TimeOfDay initial,
}) => showPosDialog<TimeOfDay>(
  context: context,
  builder: (_) => _TimeDialog(title: title, initial: initial),
);

class _TimeDialog extends StatefulWidget {
  const _TimeDialog({required this.title, required this.initial});
  final String title;
  final TimeOfDay initial;

  @override
  State<_TimeDialog> createState() => _TimeDialogState();
}

class _TimeDialogState extends State<_TimeDialog> {
  late var _time = widget.initial;

  Widget _part(String label, int count, int value, ValueChanged<int> onPick) =>
      Expanded(
        child: DropdownButtonFormField<int>(
          initialValue: value,
          decoration: InputDecoration(labelText: label),
          dropdownColor: PosColors.surface,
          menuMaxHeight: 320,
          items: [
            for (var i = 0; i < count; i++)
              DropdownMenuItem(
                value: i,
                child: Text(i.toString().padLeft(2, '0')),
              ),
          ],
          onChanged: (v) {
            if (v != null) setState(() => onPick(v));
          },
        ),
      );

  @override
  Widget build(BuildContext context) => PosFormDialog(
    compact: true,
    title: widget.title,
    maxWidth: 400,
    body: Row(
      spacing: 12,
      children: [
        _part('Jam', 24, _time.hour, (v) => _time = _time.replacing(hour: v)),
        _part(
          'Menit',
          60,
          _time.minute,
          (v) => _time = _time.replacing(minute: v),
        ),
      ],
    ),
    actions: [
      PosButton.secondary(
        label: 'Batal',
        size: PosButtonSize.md,
        onPressed: () => Navigator.pop(context),
      ),
      PosButton.primary(
        label: 'Pilih',
        size: PosButtonSize.md,
        onPressed: () => Navigator.pop(context, _time),
      ),
    ],
  );
}
