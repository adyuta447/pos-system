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
import 'package:pos_kasir/features/kasir/delivery_fields.dart';
import 'package:pos_kasir/main.dart';
import 'package:pos_ui/pos_ui.dart';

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

  testWidgets('delivery wajib kurir, kurir sendiri bisa ditambah', (t) async {
    t.view.physicalSize = const Size(1173, 768);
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
      await catalog.saveProduct(
        ProductView(
          id: '',
          name: 'Es Teh',
          price: 5000,
          categoryId: cat,
          stock: 10,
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
    await _settle(t);
    await t.tap(find.text('Es Teh').first);
    await _settle(t);
    await t.tap(find.text('Delivery'));
    await _settle(t);

    PosButton bayar() =>
        t.widget<PosButton>(find.widgetWithText(PosButton, 'Bayar Rp5.000'));
    expect(find.text('Kurir (wajib)'), findsOneWidget);
    expect(bayar().onPressed, isNull); // belum pilih kurir

    await t.tap(find.text('Kurir baru'));
    await _settle(t);
    await t.enterText(
      find.widgetWithText(TextFormField, 'Nama kurir'),
      'Gojek',
    );
    await t.tap(find.text('Simpan'));
    await _settle(t);
    expect(find.text('Kurir sudah ada'), findsOneWidget); // bawaan
    await t.enterText(
      find.widgetWithText(TextFormField, 'Nama kurir'),
      'Kurir Toko',
    );
    await t.tap(find.text('Simpan'));
    await _settle(t);

    expect(find.text('Kurir Toko'), findsOneWidget);
    expect(bayar().onPressed, isNull); // kurir terpilih, ongkir belum diisi

    // Ongkir ditagih: masuk total pelanggan.
    await t.enterText(
      find.descendant(
        of: find.byType(DeliveryFields),
        matching: find.byType(TextField),
      ),
      '3000',
    );
    await _settle(t);
    expect(find.text('Ongkir'), findsOneWidget);
    expect(find.text('Rp3.000'), findsOneWidget);
    expect(
      t
          .widget<PosButton>(find.widgetWithText(PosButton, 'Bayar Rp8.000'))
          .onPressed,
      isNotNull,
    );
    final saved = await t.runAsync(() => LocalSettingsRepository(db).get());
    expect(saved!.customCouriers, ['Kurir Toko']);
    expect(t.takeException(), isNull);

    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  });
}
