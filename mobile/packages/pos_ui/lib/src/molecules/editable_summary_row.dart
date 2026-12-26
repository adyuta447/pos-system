import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';

/// Baris ringkasan yang bisa diketuk untuk diisi. [value] null = belum diisi, tampil "Tambah".
class EditableSummaryRow extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback onTap;
  const EditableSummaryRow(
    this.label, {
    super.key,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Row(
          spacing: 8,
          children: [
            Expanded(child: Text(label, style: PosText.bodyMuted)),
            Text(
              value ?? 'Tambah',
              style: PosText.body.copyWith(fontWeight: FontWeight.w500),
            ),
            Icon(
              value == null ? LucideIcons.plus : LucideIcons.pencil,
              size: 16,
              color: PosColors.ink,
            ),
          ],
        ),
      ),
    ),
  );
}
