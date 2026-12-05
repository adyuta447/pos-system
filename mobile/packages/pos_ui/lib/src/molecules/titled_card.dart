import 'package:material_ui/material_ui.dart';

import '../tokens/pos_text.dart';
import '../tokens/pos_theme.dart';

/// Kartu bergaris dengan judul, untuk bagian laporan.
class TitledCard extends StatelessWidget {
  final String title;
  final String? trailing;
  final Widget child;

  /// Isi mengisi sisa tinggi kartu (kartu harus punya tinggi pasti, mis. sejajar kartu lain).
  final bool expand;
  const TitledCard({
    super.key,
    required this.title,
    this.trailing,
    required this.child,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: posOutlined(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: PosText.heading)),
              if (trailing case final t?) Text(t, style: PosText.caption),
            ],
          ),
          const SizedBox(height: 16),
          if (expand) Expanded(child: child) else child,
        ],
      ),
    );
  }
}
