import 'package:material_ui/material_ui.dart';

import '../tokens/pos_text.dart';
import 'summary_row.dart';
import 'titled_card.dart';

class SummaryCard extends StatelessWidget {
  final String title;
  final List<(String, String)> rows;
  final String totalLabel;
  final String totalValue;
  final String? footer;
  const SummaryCard({
    super.key,
    required this.title,
    required this.rows,
    required this.totalLabel,
    required this.totalValue,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return TitledCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, (label, value)) in rows.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            SummaryRow(label, value),
          ],
          if (rows.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
          ],
          Text(totalLabel, style: PosText.label),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              totalValue,
              maxLines: 1,
              style: PosText.heading.copyWith(fontSize: 26),
            ),
          ),
          if (footer case final f?) ...[
            const SizedBox(height: 8),
            Text(f, style: PosText.caption.copyWith(height: 1.4)),
          ],
        ],
      ),
    );
  }
}
