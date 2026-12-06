import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_ui/pos_ui.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/main.dart';

Future<void> _settle(WidgetTester t) async {
  // Tombol utama menunggu jeda singkat sebelum aksinya berjalan.
  await t.pump(posActionDelay);
  for (var i = 0; i < 5; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump();
  }
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final inter = FontLoader('packages/pos_ui/Inter');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      final bytes = File('../../packages/pos_ui/assets/fonts/Inter-$w.ttf')
          .readAsBytesSync();
      inter.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await inter.load();
  });

  Future<void> close(WidgetTester t, PosDatabase db) async {
    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  }

  Future<(PosDatabase, LocalCatalogRepository)> boot(
    WidgetTester t,
    Future<void> Function(LocalCatalogRepository c) seed,
  ) async {
    t.view.physicalSize = const Size(1173, 768);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = PosDatabase(NativeDatabase.memory());
    final catalog = LocalCatalogRepository(db);
    await t.runAsync(() async {
      await LocalSettingsRepository(db).save(
        const StoreSettings(
          setupDone: true,
          storeName: 'Warung',
          userName: 'Rina',
        ),
      );
      await seed(catalog);
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const KasirApp(splashMinimum: Duration.zero),
      ),
    );
    await _settle(t);
    return (db, catalog);
  }

  testWidgets('tambah subkategori dari dialog kategori', (t) async {
    final (db, catalog) = await boot(
      t,
      (c) async => c.saveCategory(name: 'Makanan'),
    );
    await t.tap(find.text('Produk').first);
    await _settle(t);
    await t.tap(find.widgetWithText(HeaderButton, 'Kategori'));
    await _settle(t);
    // Subkategori tersembunyi sampai kategori dibuka.
    expect(find.text('Tambah subkategori'), findsNothing);
    await t.tap(find.text('Makanan').last);
    await _settle(t);
    await t.tap(find.text('Tambah subkategori'));
    await _settle(t);
    await t.enterText(
      find.widgetWithText(TextFormField, 'Nama subkategori'),
      'Siap Saji',
    );
    await t.tap(find.text('Simpan'));
    await _settle(t);
    expect(find.text('Siap Saji'), findsOneWidget);
    final subs = await t.runAsync(() => catalog.watchSubcategories().first);
    expect(subs!.single.name, 'Siap Saji');
    await close(t, db);
  });

  testWidgets('form produk menyimpan subkategori', (t) async {
    late String sub;
    final (db, catalog) = await boot(t, (c) async {
      final cat = await c.saveCategory(name: 'Makanan');
      sub = await c.saveSubcategory(categoryId: cat, name: 'Siap Saji');
    });
    await t.tap(find.text('Produk').first);
    await _settle(t);
    await t.tap(find.text('Tambah produk'));
    await _settle(t);
    // Subkategori belum tampil sebelum kategori dipilih.
    expect(find.text('Subkategori (opsional)'), findsNothing);
    await t.enterText(
      find.widgetWithText(TextFormField, 'Nama produk'),
      'Nasi Uduk',
    );
    await t.enterText(find.widgetWithText(TextFormField, 'Harga'), '12000');
    await t.enterText(find.widgetWithText(TextFormField, 'Stok awal'), '5');
    await t.enterText(
      find.widgetWithText(TextFormField, 'Batas stok minimum'),
      '2',
    );
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await _settle(t);
    await t.tap(find.text('Makanan').last);
    await _settle(t);
    expect(find.text('Subkategori (opsional)'), findsOneWidget);
    await t.tap(find.byType(DropdownButtonFormField<String?>));
    await _settle(t);
    await t.tap(find.text('Siap Saji').last);
    await _settle(t);
    await t.tap(find.text('Simpan'));
    await _settle(t);
    final products = await t.runAsync(() => catalog.watchProducts().first);
    expect(
      (products!.single.name, products.single.subcategoryId),
      ('Nasi Uduk', sub),
    );
    await close(t, db);
  });

  Future<void> seedMenu(
    LocalCatalogRepository c, {
    bool cepatAktif = true,
  }) async {
    final mkn = await c.saveCategory(name: 'Makanan');
    final min = await c.saveCategory(name: 'Minuman');
    final siap = await c.saveSubcategory(categoryId: mkn, name: 'Siap Saji');
    final cepat = await c.saveSubcategory(
      categoryId: mkn,
      name: 'Cepat Saji',
      active: cepatAktif,
    );
    Future<void> add(String n, String cat, [String? sub]) => c.saveProduct(
      ProductView(
        id: '',
        name: n,
        price: 9000,
        categoryId: cat,
        subcategoryId: sub,
        stock: 5,
      ),
      isNew: true,
    );
    await add('Nasi Uduk', mkn, siap);
    await add('Burger', mkn, cepat);
    await add('Soto', mkn);
    await add('Es Teh', min);
  }

  testWidgets(
    'kasir memfilter per subkategori dan mereset saat ganti kategori',
    (t) async {
      final (db, _) = await boot(t, seedMenu);
      expect(find.widgetWithText(CategoryChip, 'Semua Makanan'), findsNothing);
      await t.tap(find.widgetWithText(CategoryChip, 'Makanan'));
      await _settle(t);
      expect(
        find.widgetWithText(CategoryChip, 'Semua Makanan'),
        findsOneWidget,
      );
      expect(find.widgetWithText(CategoryChip, 'Cepat Saji'), findsOneWidget);
      await t.tap(find.widgetWithText(CategoryChip, 'Siap Saji'));
      await _settle(t);
      expect(find.text('Nasi Uduk'), findsOneWidget);
      expect(find.text('Burger'), findsNothing);
      expect(find.text('Soto'), findsNothing);
      await t.tap(find.widgetWithText(CategoryChip, 'Minuman'));
      await _settle(t);
      expect(find.widgetWithText(CategoryChip, 'Siap Saji'), findsNothing);
      expect(find.text('Es Teh'), findsOneWidget);
      await t.tap(find.widgetWithText(CategoryChip, 'Makanan'));
      await _settle(t);
      // Subkategori ter-reset: semua makanan tampil lagi.
      expect(find.text('Burger'), findsOneWidget);
      expect(find.text('Soto'), findsOneWidget);
      await close(t, db);
    },
  );

  testWidgets('subkategori nonaktif: chip dan produknya hilang di kasir', (
    t,
  ) async {
    final (db, _) = await boot(t, (c) => seedMenu(c, cepatAktif: false));
    await t.tap(find.widgetWithText(CategoryChip, 'Makanan'));
    await _settle(t);
    expect(find.widgetWithText(CategoryChip, 'Cepat Saji'), findsNothing);
    expect(find.text('Burger'), findsNothing);
    expect(find.text('Nasi Uduk'), findsOneWidget);
    await close(t, db);
  });

  testWidgets('halaman Produk menampilkan subkategori dan tanda nonaktif', (
    t,
  ) async {
    final (db, _) = await boot(t, (c) => seedMenu(c, cepatAktif: false));
    await t.tap(find.text('Produk').first);
    await _settle(t);
    expect(find.text('Makanan › Siap Saji'), findsOneWidget);
    expect(find.text('Makanan › Cepat Saji (nonaktif)'), findsOneWidget);
    expect(find.text('Makanan'), findsWidgets);
    await close(t, db);
  });
}
