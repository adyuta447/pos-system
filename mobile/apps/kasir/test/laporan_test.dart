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
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/main.dart';
import 'package:pos_ui/pos_ui.dart';

import 'helpers.dart';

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

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await _settle(t);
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

  testWidgets(
    'Laporan penjualan: ringkasan, grafik batang, dan filter periode',
    (t) async {
      t.view.physicalSize = const Size(1173, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final db = PosDatabase(NativeDatabase.memory());
      await t.runAsync(() async {
        await LocalSettingsRepository(db).save(
          const StoreSettings(
            setupDone: true,
            storeName: 'Kopi Laris',
            userName: 'Rina',
          ),
        );
        final catalog = LocalCatalogRepository(db);
        final cat = await catalog.saveCategory(name: 'Kopi');
        final id = await catalog.saveProduct(
          ProductView(
            id: '',
            name: 'Kopi Susu',
            price: 18000,
            categoryId: cat,
            stock: 5,
          ),
          isNew: true,
        );
        final tehId = await catalog.saveProduct(
          ProductView(
            id: '',
            name: 'Es Teh',
            price: 5000,
            categoryId: cat,
            stock: 5,
          ),
          isNew: true,
        );
        final all = await catalog.watchProducts().first;
        final p = all.firstWhere((x) => x.id == id);
        final teh = all.firstWhere((x) => x.id == tehId);
        await LocalTransactionRepository(db).checkout(
          Cart(
            items: [
              CartItem(
                productId: p.id,
                name: p.name,
                price: p.price,
                qty: 2,
                stock: p.stock,
              ),
              CartItem(
                productId: teh.id,
                name: teh.name,
                price: teh.price,
                qty: 3,
                stock: teh.stock,
              ),
            ],
          ),
          PaymentMethod.cash,
          received: 60000,
        );
      });
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const KasirApp(splashMinimum: Duration.zero),
        ),
      );
      await _settle(t);
      await openTool(t, 'Laporan');

      // Hari ini: satu transaksi Rp51.000, grafik per jam, produk terlaris.
      expect(find.text('Laporan penjualan'), findsOneWidget);
      expect(find.text('Penjualan per jam'), findsOneWidget);
      expect(find.text('Rp51.000'), findsWidgets);
      // Grafik per jam + grafik produk; nama produk ada di tabel dan label grafik.
      expect(find.byType(SalesBarChart), findsNWidgets(2));
      expect(find.text('Kopi Susu'), findsNWidgets(2));

      // Urutan tabel: Terlaris = jumlah terjual, Penjualan = Rupiah.
      double rowY(String name) => t
          .getTopLeft(
            find.descendant(
              of: find.byType(DataTableCard),
              matching: find.text(name),
            ),
          )
          .dy;
      expect(rowY('Es Teh'), lessThan(rowY('Kopi Susu'))); // 3 porsi > 2
      Future<void> sortBy(String label) async {
        final f = find.descendant(
          of: find.byType(PosSegmented),
          matching: find.text(label),
        );
        await t.ensureVisible(f);
        await _tap(t, f);
      }

      await sortBy('Penjualan');
      expect(
        rowY('Kopi Susu'),
        lessThan(rowY('Es Teh')),
      ); // Rp36.000 > Rp15.000
      await sortBy('Paling sedikit');
      expect(rowY('Kopi Susu'), lessThan(rowY('Es Teh')));
      await sortBy('Nama A–Z');
      expect(rowY('Es Teh'), lessThan(rowY('Kopi Susu')));

      // Kemarin: kosong. 7 hari: grafik per hari, transaksi hari ini ikut.
      await _tap(t, find.text('Kemarin'));
      expect(find.text('Belum ada penjualan'), findsOneWidget);
      await _tap(t, find.text('7 hari'));
      expect(find.text('Penjualan per hari'), findsOneWidget);
      expect(find.text('Rp51.000'), findsWidgets);
      expect(t.takeException(), isNull);

      await t.pumpWidget(const SizedBox());
      unawaited(db.close());
      await t.pump(const Duration(seconds: 1));
    },
  );
}
