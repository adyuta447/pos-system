import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';

import 'downgrade.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late PosDatabase db;
  late LocalCatalogRepository catalog;
  late String makanan;
  late String minuman;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    catalog = LocalCatalogRepository(db);
    makanan = await catalog.saveCategory(name: 'Makanan');
    minuman = await catalog.saveCategory(name: 'Minuman');
  });
  tearDown(() => db.close());

  Future<String> addProduct(
    String name,
    String categoryId, {
    String? subcategoryId,
  }) => catalog.saveProduct(
    ProductView(
      id: '',
      name: name,
      price: 10000,
      categoryId: categoryId,
      subcategoryId: subcategoryId,
      stock: 5,
    ),
    isNew: true,
  );

  Future<ProductView> productOf(String id) async =>
      (await catalog.watchProducts().first).firstWhere((p) => p.id == id);

  test('nama subkategori unik per kategori, bebas antar kategori', () async {
    final a = await catalog.saveSubcategory(
      categoryId: makanan,
      name: 'Siap Saji',
    );
    await catalog.saveSubcategory(categoryId: minuman, name: 'Siap Saji');
    await expectLater(
      catalog.saveSubcategory(categoryId: makanan, name: 'siap saji '),
      throwsA(isA<DuplicateNameException>()),
    );
    // Ubah nama diri sendiri bukan duplikat.
    await catalog.saveSubcategory(
      id: a,
      categoryId: makanan,
      name: 'Siap saji',
    );
  });

  test('watchSubcategories mengembalikan categoryId dan active', () async {
    final id = await catalog.saveSubcategory(
      categoryId: makanan,
      name: 'Cepat Saji',
      active: false,
    );
    final subs = await catalog.watchSubcategories().first;
    expect(
      subs.single,
      SubcategoryView(
        id: id,
        categoryId: makanan,
        name: 'Cepat Saji',
        active: false,
      ),
    );
  });

  test(
    'saveProduct menyimpan subkategori dan watchProducts mengisi namanya',
    () async {
      final sub = await catalog.saveSubcategory(
        categoryId: makanan,
        name: 'Siap Saji',
      );
      final p = await productOf(
        await addProduct('Nasi Uduk', makanan, subcategoryId: sub),
      );
      expect((p.subcategoryId, p.subcategoryName), (sub, 'Siap Saji'));
    },
  );

  test('saveProduct menolak subkategori dari kategori lain', () async {
    final sub = await catalog.saveSubcategory(
      categoryId: makanan,
      name: 'Siap Saji',
    );
    final wrong = await productOf(
      await addProduct('Es Teh', minuman, subcategoryId: sub),
    );
    expect(wrong.subcategoryId, isNull);

    final nasi = await productOf(
      await addProduct('Nasi Uduk', makanan, subcategoryId: sub),
    );
    await catalog.saveProduct(nasi.copyWith(categoryId: minuman), isNew: false);
    expect((await productOf(nasi.id)).subcategoryId, isNull);
  });

  test('produk tanpa subkategori tetap tampil', () async {
    final p = await productOf(await addProduct('Soto', makanan));
    expect((p.subcategoryId, p.subcategoryName), (null, ''));
  });

  test('migrasi v13 -> v14: produk lama tetap ada tanpa subkategori', () async {
    final dir = Directory.systemTemp.createTempSync('pos_v14_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/pos.sqlite');
    var fileDb = PosDatabase(NativeDatabase(file));
    final repo = LocalCatalogRepository(fileDb);
    final cat = await repo.saveCategory(name: 'Lama');
    await repo.saveProduct(
      ProductView(id: '', name: 'Kopi', price: 5000, categoryId: cat, stock: 1),
      isNew: true,
    );
    await fileDb.close();

    fileDb = PosDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          if (raw.select('PRAGMA user_version').first.values.first !=
              PosDatabase.currentSchemaVersion) {
            return;
          }
          dropToV14(raw);
          raw.execute('DROP TABLE subcategories');
          raw.execute('ALTER TABLE products DROP COLUMN subcategory_id');
          raw.execute('PRAGMA user_version = 13');
        },
      ),
    );
    addTearDown(fileDb.close);
    final upgraded = LocalCatalogRepository(fileDb);
    final p = (await upgraded.watchProducts().first).single;
    expect((p.name, p.subcategoryId), ('Kopi', null));
    final sub = await upgraded.saveSubcategory(categoryId: cat, name: 'Panas');
    expect((await upgraded.watchSubcategories().first).single.id, sub);
  });
}
