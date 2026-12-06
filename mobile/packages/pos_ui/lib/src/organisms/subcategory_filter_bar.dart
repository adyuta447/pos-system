import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../molecules/category_chip.dart';

/// Baris chip kedua di bawah [CategoryFilterBar]. Pemanggil hanya
/// menampilkannya bila [subcategories] tidak kosong.
class SubcategoryFilterBar extends StatelessWidget {
  final String categoryName;
  final List<SubcategoryView> subcategories;

  /// Produk dalam kategori ini, untuk hitungan di chip.
  final List<ProductView> products;
  final String? selectedId;
  final ValueChanged<String?> onSelected;
  const SubcategoryFilterBar({
    super.key,
    required this.categoryName,
    required this.subcategories,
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
            label: 'Semua $categoryName',
            count: products.length,
            selected: selectedId == null,
            onTap: () => onSelected(null),
          ),
          for (final s in subcategories)
            CategoryChip(
              label: s.name,
              count: products.where((p) => p.subcategoryId == s.id).length,
              selected: s.id == selectedId,
              onTap: () => onSelected(s.id),
            ),
        ],
      ),
    );
  }
}
