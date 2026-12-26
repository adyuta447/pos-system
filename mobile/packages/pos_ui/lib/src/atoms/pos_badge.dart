import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';

enum PosBadgeTone { neutral, success, warning, danger }

/// Label status. [solid]: warna penuh dengan teks putih.
class PosBadge extends StatelessWidget {
  const PosBadge(
    this.label, {
    super.key,
    this.tone = PosBadgeTone.neutral,
    this.solid = false,
    this.icon,
  });
  final String label;
  final PosBadgeTone tone;
  final bool solid;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (color, tint) = switch (tone) {
      PosBadgeTone.neutral => (PosColors.ink, null),
      PosBadgeTone.success => (PosColors.green, PosColors.greenBg),
      PosBadgeTone.warning => (PosColors.amber, PosColors.amberBg),
      PosBadgeTone.danger => (PosColors.red, PosColors.redBg),
    };
    final fg = solid ? PosColors.onStatus : color;
    final bg = solid ? color : tint;
    // Tinggi tetap dan garis 1px di semua jenis (berisi, solid, polos), jadi ukurannya seragam.
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg ?? PosColors.surface,
        border: Border.all(
          color: bg == null ? PosColors.line : Colors.transparent,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final i?) ...[
            Icon(i, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            maxLines: 1,
            style: PosText.caption.copyWith(
              fontSize: 12,
              color: fg,
              fontWeight: bg == null ? FontWeight.w500 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
