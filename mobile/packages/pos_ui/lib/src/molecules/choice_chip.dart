import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_spacing.dart';
import '../tokens/pos_text.dart';
import '../tokens/pos_theme.dart';

/// Chip pilihan tunggal (saran, nominal cepat, kurir). Terpilih: warna merek dengan tanda centang.
/// [icon] tampil saat tidak terpilih (mis. chip aksi "+ Baru"); [onLongPress] untuk aksi tambahan.
class PosChoiceChip extends StatelessWidget {
  const PosChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.onLongPress,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.onBrand : PosColors.ink;
    return Material(
      color: selected ? context.brand : PosColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PosRadius.lg),
        side: BorderSide(color: selected ? context.brand : PosColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(PosRadius.lg),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              if (selected)
                Icon(LucideIcons.check, size: 16, color: fg)
              else if (icon != null)
                Icon(icon, size: 16, color: fg),
              Text(label, style: PosText.body.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}
