import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import 'editable_summary_row.dart';
import 'summary_row.dart';

class TotalsSummary extends StatelessWidget {
  final int subtotal;
  final String? taxLabel;
  final int tax;
  final int total;

  /// Ongkir yang ditagih; null = baris disembunyikan (bukan delivery).
  final int? deliveryFee;

  /// Diskon dalam rupiah; 0 = baris disembunyikan, kecuali [onEditDiscount] diisi.
  final int discount;
  final VoidCallback? onEditDiscount;
  const TotalsSummary({
    super.key,
    required this.subtotal,
    required this.taxLabel,
    required this.tax,
    required this.total,
    this.deliveryFee,
    this.discount = 0,
    this.onEditDiscount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SummaryRow('Subtotal', formatRupiah(subtotal)),
        if (onEditDiscount case final edit?)
          EditableSummaryRow(
            'Diskon',
            value: discount > 0 ? formatRupiah(-discount) : null,
            onTap: edit,
          )
        else if (discount > 0) ...[
          const SizedBox(height: 8),
          SummaryRow('Diskon', formatRupiah(-discount)),
        ],
        if (taxLabel case final label?) ...[
          const SizedBox(height: 8),
          SummaryRow(label, formatRupiah(tax)),
        ],
        if (deliveryFee case final fee?) ...[
          const SizedBox(height: 8),
          SummaryRow('Ongkir', formatRupiah(fee)),
        ],
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(),
        ),
        SummaryRow('Total', formatRupiah(total), strong: true),
      ],
    );
  }
}
