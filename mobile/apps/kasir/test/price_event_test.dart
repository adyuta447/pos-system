import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/main.dart';
import 'package:pos_ui/pos_ui.dart';

import 'helpers.dart';

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await loadInter();
  });

  testWidgets('pita, harga coret, lalu harga normal setelah event lewat', (
    t,
  ) async {
    t.view.physicalSize = const Size(1173, 768);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var now = DateTime(2026, 12, 12, 21);
    final db = PosDatabase(NativeDatabase.memory());
    await t.runAsync(() async {
      await LocalSettingsRepository(db)
          .save(const StoreSettings(setupDone: true, storeName: 'Warung'));
      final catalog = LocalCatalogRepository(db);
      final id = await catalog.saveProduct(
        ProductView(
          id: '',
          name: 'Kopi Susu',
          price: 18000,
          categoryId: await catalog.saveCategory(name: 'Kopi'),
          stock: 9,
        ),
        isNew: true,
      );
      await LocalPriceEventRepository(db).save(
        name: 'Lawan harga',
        startAt: DateTime(2026, 12, 10),
        endAt: DateTime(2026, 12, 12, 22),
        prices: {id: 15000},
      );
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const KasirApp(splashMinimum: Duration.zero),
      ),
    );
    await settle(t);
    expect(find.text('s/d 12 Des 22:00'), findsOneWidget);
    expect(find.text('Rp18.000'), findsOneWidget); // harga coret

    await tapAndSettle(t, find.widgetWithText(ProductTile, 'Kopi Susu'));
    expect(find.text('Bayar Rp15.000'), findsOneWidget);

    now = DateTime(2026, 12, 12, 22); // tepat di akhir: sudah selesai
    await tapAndSettle(t, find.widgetWithText(ProductTile, 'Kopi Susu'));
    expect(find.text('Bayar Rp36.000'), findsOneWidget);

    // Mundur ke dalam jendela lalu lewati lagi saat halaman bayar terbuka.
    now = DateTime(2026, 12, 12, 21);
    await tapAndSettle(t, find.text('Bayar Rp36.000'));
    expect(find.text('Pembayaran'), findsOneWidget);
    expect(find.text('Rp30.000'), findsWidgets);
    now = DateTime(2026, 12, 13);
    await tapAndSettle(t, find.text('Uang pas'));
    await tapAndSettle(t, find.text('Konfirmasi pembayaran'));
    expect(find.textContaining('Harga berubah'), findsOneWidget);
    expect(find.text('Pembayaran berhasil'), findsNothing);
    expect(find.text('Rp36.000'), findsWidgets);
    expect(t.takeException(), isNull);

    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  });

  for (final size in const [Size(1173, 768), Size(360, 780)]) {
    testWidgets(
      'buat event lalu kembalikan ke harga normal, lebar ${size.width}',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final db = PosDatabase(NativeDatabase.memory());
        await t.runAsync(() async {
          await LocalSettingsRepository(db)
              .save(const StoreSettings(setupDone: true, storeName: 'Warung'));
          final catalog = LocalCatalogRepository(db);
          await catalog.saveProduct(
            ProductView(
              id: '',
              name: 'Es Teh',
              price: 5000,
              categoryId: await catalog.saveCategory(name: 'Minum'),
              stock: 9,
            ),
            isNew: true,
          );
        });
        await t.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(db)],
            child: const KasirApp(splashMinimum: Duration.zero),
          ),
        );
        await settle(t);
        await tapAndSettle(t, find.text('Produk').first);
        await tapAndSettle(t, find.text('Event Harga'));
        await tapAndSettle(t, find.text('Buat event'));
        await t.enterText(
          find.widgetWithText(TextFormField, 'Nama event'),
          'Promo',
        );
        await settle(t);
        // Batas waktu wajib: tidak ada pilihan tanpa akhir.
        expect(find.text('Sampai dikembalikan'), findsNothing);
        await tapAndSettle(t, find.text('Jam selesai'));
        await tapAndSettle(t, find.text('Batal').last);
        await tapAndSettle(t, find.text('Pilih semua'));
        await tapAndSettle(t, find.text('Potong %'));
        await t.enterText(find.widgetWithText(TextField, 'Nilai'), '20');
        await tapAndSettle(t, find.text('Terapkan'));
        expect(find.text('4.000'), findsOneWidget);
        await tapAndSettle(t, find.text('Simpan'));
        // Event baru langsung terbuka di panel rincian.
        expect(find.text('Rp4.000 dari Rp5.000'), findsOneWidget);
        expect(find.widgetWithText(PriceEventBadge, 'Aktif'), findsWidgets);

        await tapAndSettle(t, find.text('Kembalikan ke harga normal'));
        expect(find.widgetWithText(PriceEventBadge, 'Selesai'), findsWidgets);
        expect(find.text('Kembalikan ke harga normal'), findsNothing);
        expect(t.takeException(), isNull);

        await t.pumpWidget(const SizedBox());
        unawaited(db.close());
        await t.pump(const Duration(seconds: 1));
      },
    );
  }
}
