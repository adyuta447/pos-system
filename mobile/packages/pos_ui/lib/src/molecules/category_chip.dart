import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';
import '../tokens/pos_theme.dart';

class CategoryChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  const CategoryChip({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? context.onBrand : PosColors.ink;
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: posRaised(
          radius: 999,
          color: selected ? context.brand : null,
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.fromLTRB(18, 0, 12, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: PosText.itemName.copyWith(color: fg)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? context.onBrand.withValues(alpha: 0.2)
                        : PosColors.subtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: PosText.label.copyWith(
                      fontSize: 12,
                      color: selected ? context.onBrand : PosColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
