import 'models.dart';

/// Subkategori aktif milik [categoryId]; kosong jika kategori belum dipilih.
List<SubcategoryView> activeSubcategoriesOf(
  String? categoryId,
  List<SubcategoryView> all,
) => categoryId == null
    ? const []
    : [
        for (final s in all)
          if (s.active && s.categoryId == categoryId) s,
      ];

/// Produk yang boleh dijual di kasir: aktif, kategori aktif, dan subkategori
/// (jika ada) aktif.
List<ProductView> sellableProducts(
  List<ProductView> products,
  List<CategoryView> categories,
  List<SubcategoryView> subcategories,
) {
  final activeCats = {
    for (final c in categories)
      if (c.active) c.id,
  };
  final inactiveSubs = {
    for (final s in subcategories)
      if (!s.active) s.id,
  };
  return [
    for (final p in products)
      if (p.active &&
          activeCats.contains(p.categoryId) &&
          !inactiveSubs.contains(p.subcategoryId))
        p,
  ];
}

/// Filter kategori, subkategori (hanya jika kategori dipilih), lalu teks.
List<ProductView> filterCatalog(
  List<ProductView> products, {
  String? categoryId,
  String? subcategoryId,
  String query = '',
  bool matchCategoryNames = false,
}) {
  final q = query.trim().toLowerCase();
  bool has(String? s) => s != null && s.toLowerCase().contains(q);
  return [
    for (final p in products)
      if ((categoryId == null || p.categoryId == categoryId) &&
          (categoryId == null ||
              subcategoryId == null ||
              p.subcategoryId == subcategoryId) &&
          (has(p.name) ||
              has(p.sku) ||
              (matchCategoryNames &&
                  (has(p.categoryName) || has(p.subcategoryName)))))
        p,
  ];
}
