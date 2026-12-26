import 'package:material_ui/material_ui.dart';

import '../tokens/pos_text.dart';
import 'share_row.dart';
import 'summary_row.dart';
import 'titled_card.dart';

/// Kartu rincian: satu total di judul, lalu tiap bagian dengan nilai, persen, dan batang.
/// Dipakai di tab laporan untuk "per kategori", "per kurir", "per bahan".
class BreakdownCard extends StatelessWidget {
  const BreakdownCard({
    super.key,
    required this.title,
    required this.items,
    this.total,
    this.icons,
    this.empty = 'Belum ada data.',
  });
  final String title;

  /// (label, nilai tampil, bagian 0..1).
  final List<(String, String, double)> items;
  final String? total;

  /// Opsional, satu ikon per item (mis. metode bayar).
  final List<IconData>? icons;
  final String empty;

  @override
  Widget build(BuildContext context) {
    return TitledCard(
      title: title,
      child: items.isEmpty
          ? Text(empty, style: PosText.bodyMuted)
          : Column(
              spacing: 14,
              children: [
                // Total di baris sendiri supaya judul panjang tidak membungkus.
                if (total case final t?) SummaryRow('Total', t),
                for (final (i, (label, value, fraction)) in items.indexed)
                  ShareRow(
                    icon: icons?[i],
                    label: label,
                    value: value,
                    fraction: fraction.clamp(0.0, 1.0),
                  ),
              ],
            ),
    );
  }
}
