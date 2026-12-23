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
          if (strong)
            // Label total sepanjang isinya (maks. separuh baris) supaya tidak patah di layar HP.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * 0.5),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PosText.totalLabel,
              ),
            )
          else
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: PosText.bodyMuted,
              ),
            ),
          const SizedBox(width: 12),
          if (strong)
            // Angka total besar: mengecil bila font sistem besar, tidak patah ke baris kedua.
            Expanded(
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
