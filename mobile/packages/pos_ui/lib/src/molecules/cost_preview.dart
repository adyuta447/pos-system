import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';
import 'summary_row.dart';

/// Pratinjau hasil hitung yang ikut berubah saat isian diubah (HPP per porsi, biaya bahan).
/// Satu angka utama di kanan, rincian di bawahnya, [note] untuk keterangan kecil. Latar solid.
class CostPreview extends StatelessWidget {
  const CostPreview({
    super.key,
    required this.label,
    required this.value,
    this.rows = const [],
    this.note,
  });
  final String label;
  final String value;
  final List<(String, String)> rows;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PosColors.subtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 12,
            children: [
              Text(label, style: PosText.bodyStrong),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: PosText.heading.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          for (final (l, v) in rows) ...[
            const SizedBox(height: 8),
            SummaryRow(l, v),
          ],
          if (note case final n?) ...[
            const SizedBox(height: 8),
            Text(n, style: PosText.caption.copyWith(height: 1.4)),
          ],
        ],
      ),
    );
  }
}
