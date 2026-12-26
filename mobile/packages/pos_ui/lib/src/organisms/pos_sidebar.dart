import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_spacing.dart';
import '../tokens/pos_text.dart';
import '../tokens/pos_theme.dart';

class PosNavItem {
  final IconData icon;
  final String label;
  const PosNavItem(this.icon, this.label);
}

/// Navigasi samping 88dp: menu utama, lalu [footer] di bawah.
class PosSidebar extends StatelessWidget {
  final List<PosNavItem> items;

  final int selected;
  final ValueChanged<int> onSelect;
  final Widget? footer;
  const PosSidebar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelect,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final short = PosBreakpoints.isShort(context);
    return Container(
      width: 88,
      margin: const EdgeInsets.fromLTRB(8, 8, 0, 8),
      decoration: posRaised(radius: 24),
      child: Column(
        children: [
          SizedBox(height: short ? 8 : 16),
          // Layar landscape pendek: menu digulir, footer tetap terlihat.
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final (i, item) in items.indexed)
                    _NavButton(
                      item: item,
                      active: i == selected,
                      onTap: () => onSelect(i),
                      short: short,
                    ),
                ],
              ),
            ),
          ),
          if (footer case final f?) ...[const SizedBox(height: 8), f],
          SizedBox(height: short ? 8 : 16),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final PosNavItem item;
  final bool active;
  final VoidCallback onTap;
  final bool short;
  const _NavButton({
    required this.item,
    required this.active,
    required this.onTap,
    this.short = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? context.onBrand : PosColors.muted;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Material(
        type: MaterialType.transparency,
        child: Ink(
          decoration: active
              ? posRaised(radius: PosRadius.lg, color: context.brand)
              : null,
          child: InkWell(
            borderRadius: BorderRadius.circular(PosRadius.lg),
            onTap: onTap,
            child: Semantics(
              selected: active,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: short ? 6 : 10),
                child: Column(
                  children: [
                    Icon(item.icon, size: 22, color: color),
                    const SizedBox(height: 4),
                    // Label panjang (mis. Pengeluaran) mengecil sedikit, tidak terpotong.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.label,
                        maxLines: 1,
                        softWrap: false,
                        style: PosText.label.copyWith(
                          fontSize: 11,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
