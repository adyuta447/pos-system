import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';

/// Isi panel samping: judul, tombol X untuk menutup, lalu [children] yang bisa digulir.
/// Sama dengan panel detail transaksi di Riwayat; dipakai bersama [SplitLayout].
class DetailPanel extends StatelessWidget {
  const DetailPanel({
    super.key,
    required this.title,
    this.subtitle,
    required this.onClose,
    required this.children,
    this.footer,
  });
  final String title;
  final String? subtitle;
  final VoidCallback onClose;
  final List<Widget> children;

  /// Tetap di bawah panel saat [children] digulir (tombol aksi, pratinjau).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: PosText.title),
                    if (subtitle case final s?) ...[
                      const SizedBox(height: 2),
                      Text(s, style: PosText.subtitle),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Tutup rincian',
                onPressed: onClose,
                icon: const Icon(LucideIcons.x, size: 20),
                color: PosColors.ink,
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: children.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (_, i) => children[i],
          ),
        ),
        if (footer case final f?) ...[
          const Divider(),
          Padding(padding: const EdgeInsets.all(20), child: f),
        ],
      ],
    );
  }
}
