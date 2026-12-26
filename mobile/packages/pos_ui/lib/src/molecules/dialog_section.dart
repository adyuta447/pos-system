import 'package:material_ui/material_ui.dart';

import '../tokens/pos_text.dart';

/// Bagian di dalam dialog: judul, keterangan kecil, tombol di kanan, lalu isi bagian.
class DialogSection extends StatelessWidget {
  const DialogSection({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.children = const [],
  });
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: PosText.heading)),
            ?trailing,
          ],
        ),
        if (subtitle case final s?) ...[
          const SizedBox(height: 2),
          Text(s, style: PosText.caption.copyWith(height: 1.4)),
        ],
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }
}
