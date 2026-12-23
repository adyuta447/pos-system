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

  testWidgets('produk baru langsung lanjut ke form modal', (t) async {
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
        ProductView(id: '', name: 'Es Teh', price: 5000, categoryId: cat),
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
    await t.tap(find.text('Produk').first);
    await _settle(t);
    await t.tap(find.text('Tambah produk'));
    await _settle(t);
    await t.enterText(
      find.widgetWithText(TextFormField, 'Nama produk'),
      'Kopi Hitam',
    );
    await t.enterText(find.widgetWithText(TextFormField, 'Harga'), '12000');
    await t.enterText(find.widgetWithText(TextFormField, 'Stok awal'), '5');
    await t.enterText(
      find.widgetWithText(TextFormField, 'Batas stok minimum'),
      '2',
    );
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await _settle(t);
    await t.tap(find.text('Kopi').last);
    await _settle(t);
    await t.tap(find.text('Simpan'));
    await _settle(t);
    // Setelah tersimpan, form HPP produk itu terbuka dan bisa ditutup.
    expect(find.text('Modal Kopi Hitam'), findsOneWidget);
    await t.tap(find.text('Batal'));
    await _settle(t);
    expect(find.text('Modal Kopi Hitam'), findsNothing);
    // Detail produk menawarkan Atur HPP bila belum diisi.
    expect(find.text('Atur modal'), findsOneWidget);

    // Pusat notifikasi mencatat tambah produk; ketuk langsung ke produk itu dari halaman lain.
    await t.tap(find.text('Biaya').first);
    await _settle(t);
    expect(find.text('Atur modal'), findsNothing);
    await t.tap(find.byTooltip('Notifikasi'));
    await _settle(t);
    expect(find.textContaining('Produk ditambah'), findsWidgets);
    await t.tap(find.textContaining('Kopi Hitam').first);
    await _settle(t);
    expect(
      find.text('Atur modal'),
      findsOneWidget,
    ); // produk terpilih di halaman Produk
    expect(t.takeException(), isNull);

    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  });
}
