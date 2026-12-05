import 'package:material_ui/material_ui.dart';

import '../tokens/pos_text.dart';

class SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;
  final Color? valueColor;
  const SummaryRow(
    this.label,
    this.value, {
    super.key,
    this.strong = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final valueStyle = strong
        ? PosText.total
        : PosText.body.copyWith(fontWeight: FontWeight.w500);
    // Nilai panjang (mis. tanggal) turun ke baris kedua (maks. 60% lebar); label tidak terhimpit.
    return LayoutBuilder(
      builder: (context, box) => Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: strong ? PosText.totalLabel : PosText.bodyMuted,
            ),
          ),
          const SizedBox(width: 12),
          if (strong)
            // Angka total besar: mengecil bila font sistem besar, tidak patah ke baris kedua.
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  maxLines: 1,
                  style: valueStyle.copyWith(color: valueColor),
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6),
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: valueStyle.copyWith(color: valueColor),
              ),
            ),
        ],
      ),
    );
  }
}
