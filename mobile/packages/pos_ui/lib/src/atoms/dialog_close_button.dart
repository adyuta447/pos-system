import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';

/// Tombol X di pojok dialog. Memakai `maybePop`, jadi dialog yang punya perubahan belum
/// tersimpan bertanya dulu sebelum ditutup. [enabled] false (mis. sedang menyimpan) menonaktifkannya.
class DialogCloseButton extends StatelessWidget {
  const DialogCloseButton({super.key, this.enabled = true});
  final bool enabled;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Tutup',
    icon: Icon(LucideIcons.x, size: 20, color: PosColors.ink),
    onPressed: enabled ? () => Navigator.of(context).maybePop() : null,
  );
}
