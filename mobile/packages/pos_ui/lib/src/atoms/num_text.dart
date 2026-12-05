import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';

/// Angka di sel tabel: lebar digit sama (tabular) supaya kolom rata kanan terbaca lurus.
class NumText extends StatelessWidget {
  const NumText(this.value, {super.key, this.strong = false, this.color});
  final String value;
  final bool strong;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final base = strong ? PosText.bodyStrong : PosText.bodyMuted;
    return Text(
      value,
      maxLines: 1,
      style: base.copyWith(
        color: color ?? (strong ? PosColors.ink : null),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
