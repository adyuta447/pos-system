import 'package:test/test.dart';
import 'package:pos_core/pos_core.dart';

void main() {
  const categories = [
    CategoryView(id: 'mkn', name: 'Makanan'),
    CategoryView(id: 'snk', name: 'Snack', active: false),
  ];
  const subs = [
    SubcategoryView(id: 'siap', categoryId: 'mkn', name: 'Siap Saji'),
    SubcategoryView(
      id: 'cepat',
      categoryId: 'mkn',
      name: 'Cepat Saji',
      active: false,
    ),
  ];
  const all = [
    ProductView(
      id: '1',
      name: 'Nasi',
      price: 1,
      categoryId: 'mkn',
      categoryName: 'Makanan',
      subcategoryId: 'siap',
      subcategoryName: 'Siap Saji',
    ),
    ProductView(
      id: '2',
      name: 'Burger',
      price: 1,
      categoryId: 'mkn',
      categoryName: 'Makanan',
      subcategoryId: 'cepat',
      subcategoryName: 'Cepat Saji',
    ),
    ProductView(
      id: '3',
      name: 'Soto',
      price: 1,
      categoryId: 'mkn',
      categoryName: 'Makanan',
    ),
    ProductView(
      id: '4',
      name: 'Kripik',
      price: 1,
      categoryId: 'snk',
      categoryName: 'Snack',
    ),
  ];
  List<String> names(List<ProductView> l) => [for (final p in l) p.name];

  test('sellableProducts membuang kategori dan subkategori nonaktif', () {
    expect(names(sellableProducts(all, categories, subs)), ['Nasi', 'Soto']);
  });

  test('filterCatalog menyaring kategori lalu subkategori', () {
    expect(
      names(filterCatalog(all, categoryId: 'mkn', subcategoryId: 'siap')),
      ['Nasi'],
    );
  });

  test('subkategori diabaikan jika kategori tidak dipilih', () {
    expect(names(filterCatalog(all, subcategoryId: 'siap')).length, 4);
  });

  test('query mencocokkan nama kategori hanya jika diminta', () {
    expect(filterCatalog(all, query: 'siap'), isEmpty);
    expect(
      names(filterCatalog(all, query: ' Siap ', matchCategoryNames: true)),
      ['Nasi'],
    );
  });

  test('activeSubcategoriesOf hanya subkategori aktif milik kategori', () {
    expect(
      [for (final s in activeSubcategoriesOf('mkn', subs)) s.id],
      ['siap'],
    );
    expect(activeSubcategoriesOf(null, subs), isEmpty);
  });
}
