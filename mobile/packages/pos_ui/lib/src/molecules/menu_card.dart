import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_spacing.dart';
import '../tokens/pos_text.dart';
import '../tokens/pos_theme.dart';

/// Kartu menu timbul: ikon besar tanpa latar, judul, penjelasan singkat; ketuk = buka halamannya.
class MenuCard extends StatelessWidget {
  const MenuCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(PosRadius.field);
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: posRaised(radius: PosRadius.field),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 56, color: PosColors.ink),
                const SizedBox(height: 16),
                Text(title, style: PosText.itemName),
                const SizedBox(height: 4),
                Text(description, style: PosText.bodyMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Susunan [MenuCard] yang menyesuaikan lebar: 1 kolom di HP, 2 di layar sedang, 3 di lebar.
class MenuGrid extends StatelessWidget {
  const MenuGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 16.0;
      final columns = box.maxWidth < 560
          ? 1
          : box.maxWidth < 900
          ? 2
          : 3;
      final width = (box.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final c in children) SizedBox(width: width, child: c)],
      );
    },
  );
}
