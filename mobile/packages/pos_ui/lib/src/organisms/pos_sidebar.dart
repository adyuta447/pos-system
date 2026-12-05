import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_breakpoints.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_theme.dart';
import '../tokens/pos_text.dart';

class PosNavItem {
  final IconData icon;
  final String label;
  const PosNavItem(this.icon, this.label);
}

/// Navigasi samping 88dp: logo, menu utama, lalu [bottomItems] dan [footer] di bawah.
class PosSidebar extends StatelessWidget {
  const PosSidebar({
    super.key,
    required this.items,
    this.bottomItems = const [],
    required this.selected,
    required this.onSelect,
    this.footer,
    this.logo,
  });

  /// Logo toko di kotak atas; null = ikon toko.
  final ImageProvider? logo;
  final List<PosNavItem> items;
  final List<PosNavItem> bottomItems;

  /// Index gabungan [items] lalu [bottomItems].
  final int selected;
  final ValueChanged<int> onSelect;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final short = PosBreakpoints.isShort(context);
    return SizedBox(
      width: 88,
      child: Column(
        children: [
          SizedBox(height: short ? 8 : 16),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: context.brand,
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: switch (logo) {
              final img? => ColoredBox(
                color: PosColors.surface,
                child: Image(
                  image: img,
                  fit: BoxFit.contain,
                  semanticLabel: 'Logo toko',
                  errorBuilder: (_, _, _) =>
                      Icon(LucideIcons.store, color: context.onBrand, size: 24),
                ),
              ),
              null => Icon(LucideIcons.store, color: context.onBrand, size: 24),
            },
          ),
          SizedBox(height: short ? 8 : 20),
          // Layar landscape pendek: menu digulir, logo dan footer tetap terlihat.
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
          for (final (i, item) in bottomItems.indexed)
            _NavButton(
              item: item,
              active: items.length + i == selected,
              onTap: () => onSelect(items.length + i),
              short: short,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Material(
        color: active ? context.brand : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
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
                      style: PosText.label.copyWith(fontSize: 11, color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
