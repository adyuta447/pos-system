// Smoke test mobile-dev: layar HPP/BEP terbuka tanpa overflow di ukuran tablet.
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
import 'package:pos_kasir/app/format.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/main.dart';
import 'package:pos_ui/pos_ui.dart';

Future<PosDatabase> _seeded() async {
  final db = PosDatabase(NativeDatabase.memory());
  await LocalSettingsRepository(db)
      .save(const StoreSettings(setupDone: true, storeName: 'Warung', userName: 'Rina'));
  final catalog = LocalCatalogRepository(db);
  final cat = await catalog.saveCategory(name: 'Makanan');
  final nasi = await catalog.saveProduct(
    ProductView(id: '', name: 'Nasi Ayam Goreng', price: 20000, categoryId: cat, stock: 50),
    isNew: true,
  );
  await catalog.saveProduct(
    ProductView(id: '', name: 'Es Teh', price: 5000, categoryId: cat, stock: 50),
    isNew: true,
  );
  final gas = await catalog.saveConsumable(
    const ConsumableView(
      id: '',
      name: 'Gas',
      kind: ConsumableKind.yieldBased,
      unitLabel: 'tabung',
      lastPrice: 22000,
      portionsPerUnit: 200,
    ),
  );
  await catalog.saveConsumable(
    const ConsumableView(
      id: '',
      name: 'Beras',
      kind: ConsumableKind.ingredient,
      unitLabel: 'g',
      lastPrice: 14000,
      portionsPerUnit: 1000,
    ),
  );
  await catalog.saveConsumable(
    const ConsumableView(
      id: '',
      name: 'Rice cooker',
      kind: ConsumableKind.appliance,
      watt: 400,
      cookMinutes: 30,
      warmWatt: 40,
      warmMinutes: 240,
      portionsPerCook: 20,
    ),
  );
  await catalog.saveProductCost(
    ProductCost(
      productId: nasi,
      direct: const [DirectCost(name: 'Ayam', costPerPortion: 7000)],
      consumables: [ConsumableLink(consumableId: gas)],
    ),
  );
  final p = (await catalog.watchProducts().first).firstWhere((p) => p.id == nasi);
  await LocalTransactionRepository(db).checkout(
    Cart(
      items: [CartItem(productId: p.id, name: p.name, price: p.price, qty: 4, stock: p.stock)],
    ),
    PaymentMethod.qrisManual,
  );
  await LocalExpenseRepository(db).save(
    category: 'Operasional',
    amount: 2500000,
    source: ExpensePaymentSource.nonCash,
    date: DateTime.now(),
    item: 'Sewa',
  );
  return db;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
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
      final bytes = File('../../packages/pos_ui/assets/fonts/Inter-$w.ttf').readAsBytesSync();
      inter.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await inter.load();
  });

  test('tarif: titik ribuan otomatis, koma desimal', () {
    String type(String text) => DecimalThousandsInputFormatter()
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
        .text;
    expect(
      [type('1500'), type('1.5007'), type('1500,7'), type('1500.'), type('1500,705')],
      ['1.500', '15.007', '1.500,7', '1.500,', ''],
    );
    expect(parseSen(type('1500,70')), 150070);
  });

  test('takaran desimal: format dan parse × 1000', () {
    expect(
      [parseAmount('0,5'), parseAmount('1.5'), parseAmount('200'), parseAmount('1,2345')],
      [500, 1500, 200000, null],
    );
    expect([formatAmount(500), formatAmount(200000), formatAmount(1250)], ['0,5', '200', '1,25']);
  });

  for (final size in const [Size(1000, 576), Size(1280, 800)]) {
    testWidgets('layar HPP dan BEP tanpa overflow di $size', (t) async {
      final db = (await t.runAsync(_seeded))!;
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(overrides: [databaseProvider.overrideWithValue(db)], child: const KasirApp()),
      );
      await _settle(t);

      // 4 × 20.000 terjual (HPP 7.110), biaya tetap 2.500.000: BEP 3.878.976, harian 149.192.
      expect(find.text('Hari ini: 54% menuju BEP harian'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'kasir');

      // Delivery: input ongkir muncul, total pelanggan tidak berubah.
      await _tap(t, find.text('Nasi Ayam Goreng').first);
      await _tap(t, find.text('Delivery'));
      expect(find.text('Ongkir driver'), findsOneWidget);
      await _tap(t, find.text('Gojek'));
      expect(find.text('Bayar Rp20.000'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'delivery');
      await _tap(t, find.text('Dine in'));
      expect(find.text('Ongkir driver'), findsNothing);

      await _tap(t, find.text('BEP').first);
      expect(find.text('Laporan BEP'), findsOneWidget);
      expect(find.textContaining('HPP belum diatur'), findsWidgets);
      expect(t.takeException(), isNull, reason: 'laporan');
      for (final tab in ['Laba', 'Harian', 'Arus kas', 'Biaya variabel', 'Biaya tetap', 'Delivery']) {
        await _tap(t, find.text(tab).last);
        expect(t.takeException(), isNull, reason: 'tab $tab');
      }
      expect(find.text('Saldo berjalan'), findsNothing); // tab Delivery aktif, bukan Arus kas
      await _tap(t, find.text('Ringkasan').last);

      await _tap(t, find.text('Atur BEP'));
      expect(find.text('Tarif listrik PLN'), findsOneWidget);
      expect(find.text('Hari buka per bulan'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'pengaturan bep');
      await _tap(t, find.text('Batal'));

      // Resep diatur dari halaman BEP: tap baris produk.
      await _tap(t, find.text('Nasi Ayam Goreng').first);
      expect(find.text('HPP Nasi Ayam Goreng'), findsOneWidget);
      // 7.000 + gas 110
      expect(
        find.descendant(of: find.byType(PosFormDialog), matching: find.text('Rp7.110')),
        findsOneWidget,
      );
      expect(find.text('Resep: bahan baku per porsi'), findsOneWidget);
      // Regresi: centang bahan baku dengan takaran masih kosong tidak boleh crash.
      await _tap(t, find.byType(Checkbox).first);
      expect(t.takeException(), isNull, reason: 'takaran kosong');
      expect(find.text('Takaran'), findsOneWidget);
      // Takaran desimal: 0,5 g beras × Rp14.000/1.000 g = Rp7.
      await t.enterText(find.widgetWithText(TextFormField, 'Takaran'), '0,5');
      await _settle(t);
      expect(
        find.descendant(of: find.byType(PosFormDialog), matching: find.text('Rp7')),
        findsOneWidget,
      );
      expect(t.takeException(), isNull, reason: 'hpp form');
      await _tap(t, find.text('Batal'));

      await _tap(t, find.text('Bahan baku & alat'));
      expect(find.textContaining('Rp520 / pakai'), findsOneWidget);
      expect(find.textContaining('token Rp10.000'), findsOneWidget);
      expect(find.text('Habis pakai (gas, minyak)'), findsOneWidget);
      expect(find.text('Listrik alat'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'bahan');
      await _tap(t, find.text('Tambah'));
      expect(find.text('Isi kemasan'), findsOneWidget); // bawaan: bahan baku
      expect(t.takeException(), isNull, reason: 'form bahan baku');
      await _tap(t, find.text('Batal'));
      await _tap(t, find.text('Tutup'));

      // Produk tetap jalur cepat: tidak ada input HPP di sini.
      await _tap(t, find.text('Produk').first);
      await _tap(t, find.text('Nasi Ayam Goreng').first);
      expect(find.text('Ubah HPP'), findsNothing);

      await _tap(t, find.text('Pengeluaran').first);
      await _tap(t, find.text('Tambah pengeluaran'));
      expect(find.text('Jenis biaya'), findsOneWidget);
      expect(find.text('Pembelian bahan (opsional)'), findsOneWidget);
      // Saran = bahan terdaftar, bukan produk jadi; tap = tertaut.
      expect(find.widgetWithText(ChoiceChip, 'Beras'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Es Teh'), findsNothing);
      await _tap(t, find.widgetWithText(ChoiceChip, 'Gas'));
      expect(find.text('Jumlah'), findsOneWidget); // field unit muncul karena tertaut
      // Nominal otomatis = harga terakhir × jumlah, ikut jumlah selama belum diketik manual.
      expect(find.text('22.000'), findsOneWidget);
      await t.enterText(find.widgetWithText(TextFormField, 'Jumlah'), '2');
      await _settle(t);
      expect(find.text('44.000'), findsOneWidget);
      // Centang PLN hanya muncul untuk biaya tetap yang item-nya listrik.
      await _tap(
        t,
        find.descendant(of: find.byType(PosFormDialog), matching: find.text('Biaya Tetap')),
      );
      expect(find.text('Ini tagihan listrik PLN bulanan'), findsNothing);
      await t.enterText(find.widgetWithText(TextFormField, 'Nama bahan baku'), 'Listrik PLN');
      await _settle(t);
      expect(find.text('Ini tagihan listrik PLN bulanan'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'pengeluaran');
      await _tap(t, find.text('Batal'));

      await _tap(t, find.text('Pengaturan').first);
      expect(find.text('BEP'), findsOneWidget); // hanya item navigasi sidebar, bukan tab
      expect(t.takeException(), isNull, reason: 'pengaturan');

      await _tap(t, find.text('Produk').first);
      await _tap(t, find.text('Nasi Ayam Goreng').first);
      await _tap(t, find.text('Ubah stok'));
      await t.enterText(find.widgetWithText(TextFormField, 'Jumlah stok baru'), '60');
      await _settle(t);
      await _tap(t, find.text('Simpan'));
      await _tap(t, find.text('Pengeluaran').first);
      expect(find.textContaining('Restok Nasi Ayam Goreng'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'restok auto pengeluaran');

      await t.pumpWidget(const SizedBox());
      unawaited(db.close());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
