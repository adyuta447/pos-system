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

  for (final size in const [Size(1173, 768), Size(360, 780)]) {
    testWidgets('diskon pesanan sampai bayar, lebar ${size.width}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final phone = size.width < 600;
      final db = PosDatabase(NativeDatabase.memory());
      await t.runAsync(() async {
        await LocalSettingsRepository(db)
            .save(const StoreSettings(setupDone: true, storeName: 'Warung'));
        final catalog = LocalCatalogRepository(db);
        await catalog.saveProduct(
          ProductView(
            id: '',
            name: 'Es Teh',
            price: 20000,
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
      Finder bayar(String total) => find.text('Bayar $total');
      Future<void> openCart() async {
        await tapAndSettle(t, find.widgetWithText(ProductTile, 'Es Teh'));
        if (phone) await tapAndSettle(t, find.text('Lihat keranjang'));
      }

      expect(find.text('Diskon'), findsNothing);
      await openCart();
      await tapAndSettle(t, find.text('Diskon'));
      final value = find.widgetWithText(TextFormField, 'Nilai');
      await t.enterText(value, '101');
      await tapAndSettle(t, find.text('Simpan'));
      expect(find.text('Maksimal 100%'), findsOneWidget);
      await t.enterText(value, '10');
      await t.pump();
      await tapAndSettle(t, find.text('Simpan'));
      expect(find.text('-Rp2.000'), findsOneWidget);
      expect(bayar('Rp18.000'), findsOneWidget);

      // Ganti ke rupiah: nilai persen lama tidak terbawa.
      await tapAndSettle(t, find.text('Diskon'));
      await tapAndSettle(t, find.text('Potong Rp'));
      expect(find.text('10'), findsNothing);
      await t.enterText(value, '25000');
      await tapAndSettle(t, find.text('Simpan'));
      expect(find.text('Melebihi subtotal'), findsOneWidget);
      await t.enterText(value, '5000');
      await tapAndSettle(t, find.text('Simpan'));

      await tapAndSettle(t, bayar('Rp15.000'));
      await tapAndSettle(t, find.text('Uang pas'));
      await tapAndSettle(t, find.text('Konfirmasi pembayaran'));
      expect(find.text('Rp15.000 lunas pakai Tunai'), findsOneWidget);
      await tapAndSettle(t, find.text('Transaksi baru'));

      // Pesanan berikutnya mulai tanpa diskon, juga bila keranjang dikosongkan satu per satu.
      await openCart();
      expect(bayar('Rp20.000'), findsOneWidget);
      await tapAndSettle(t, find.text('Diskon'));
      await t.enterText(value, '50');
      await tapAndSettle(t, find.text('Simpan'));
      expect(bayar('Rp10.000'), findsOneWidget);
      await tapAndSettle(t, find.byIcon(LucideIcons.minus).last);
      expect(find.text('Bayar'), findsOneWidget);
      if (phone) await tapAndSettle(t, find.byTooltip('Tutup keranjang'));
      await openCart();
      expect(bayar('Rp20.000'), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.pumpWidget(const SizedBox());
      unawaited(db.close());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
