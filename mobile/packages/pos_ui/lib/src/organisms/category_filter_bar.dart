import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../molecules/category_chip.dart';

class CategoryFilterBar extends StatelessWidget {
  final List<CategoryView> categories;
  final List<ProductView> products;
  final String? selectedId;
  final ValueChanged<String?> onSelected;
  const CategoryFilterBar({
    super.key,
    required this.categories,
    required this.products,
    required this.selectedId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          CategoryChip(
            label: 'Semua',
            count: products.length,
            selected: selectedId == null,
            onTap: () => onSelected(null),
          ),
          for (final c in categories)
            CategoryChip(
              label: c.name,
              count: products.where((p) => p.categoryId == c.id).length,
              selected: c.id == selectedId,
              onTap: () => onSelected(c.id),
            ),
        ],
      ),
    );
  }
}
