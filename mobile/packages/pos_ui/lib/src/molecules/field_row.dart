import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';

/// Beberapa kolom isian berdampingan dengan lebar sama dan jarak 12. Sejajar di atas, jadi pesan
/// error atau teks bantuan di satu kolom tidak menggeser kolom lain.
///
/// [minColumnWidth] > 0: bila ruang tidak cukup, kolom ditumpuk agar label dan teks bantuan
/// tidak terpotong (mis. di panel samping yang sempit).
class FieldRow extends StatelessWidget {
  const FieldRow({super.key, required this.children, this.minColumnWidth = 0});
  final List<Widget> children;
  final double minColumnWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // HP: dua kolom isian terlalu sempit; baris isian + tombol tetap berdampingan.
      final stack =
          (PosBreakpoints.isPhone(context) &&
              children.every((c) => c is Expanded)) ||
          box.maxWidth < minColumnWidth * children.length + 12;
      if (!stack) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: children,
        );
      }
      return Column(
        spacing: 16,
        children: [for (final c in children) c is Expanded ? c.child : c],
      );
    },
  );
}
