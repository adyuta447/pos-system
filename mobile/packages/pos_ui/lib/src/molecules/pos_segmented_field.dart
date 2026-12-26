import 'package:material_ui/material_ui.dart';

import 'pos_segmented.dart';

class PosSegmentedField extends StatelessWidget {
  final String label;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  const PosSegmentedField({
    super.key,
    required this.label,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => InputDecorator(
    isEmpty: false,
    decoration: InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      contentPadding: EdgeInsets.zero,
    ),
    child: PosSegmented(
      labels: labels,
      selected: selected,
      onChanged: onChanged,
      compact: true,
    ),
  );
}
