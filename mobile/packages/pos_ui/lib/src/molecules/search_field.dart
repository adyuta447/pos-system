import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import 'page_header.dart';

class SearchField extends StatelessWidget implements HeaderField {
  final String hint;
  final ValueChanged<String> onChanged;
  final double width;
  const SearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.width = 260,
  });

  @override
  bool get fillsWidth => true;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 48,
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(LucideIcons.search, size: 20, color: PosColors.ink),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}
