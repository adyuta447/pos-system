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

import 'helpers.dart';

Future<PosDatabase> _seeded() async {
  final db = PosDatabase(NativeDatabase.memory());
  await LocalSettingsRepository(db).save(
    const StoreSettings(setupDone: true, storeName: 'Warung', userName: 'Rina'),
  );
  final catalog = LocalCatalogRepository(db);
  final cat = await catalog.saveCategory(name: 'Makanan');
  final nasi = await catalog.saveProduct(
    ProductView(
      id: '',
      name: 'Nasi Ayam Goreng',
      price: 20000,
      categoryId: cat,
      stock: 50,
    ),
    isNew: true,
  );
  await catalog.saveProduct(
    ProductView(
      id: '',
      name: 'Es Teh',
      price: 5000,
      categoryId: cat,
      stock: 50,
    ),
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
  await catalog.saveProductCost(
    ProductCost(
      productId: nasi,
      direct: const [DirectCost(name: 'Ayam', costPerPortion: 7000)],
      consumables: [ConsumableLink(consumableId: gas)],
    ),
  );
  final p = (await catalog.watchProducts().first).firstWhere(
    (p) => p.id == nasi,
  );
  await LocalTransactionRepository(db).checkout(
    Cart(
      items: [
        CartItem(
          productId: p.id,
          name: p.name,
          price: p.price,
          qty: 4,
          stock: p.stock,
        ),
      ],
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
  await t.pump();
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

  test('tarif: titik ribuan otomatis, koma desimal', () {
    String type(String text) => DecimalThousandsInputFormatter()
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
        .text;
    expect(
      [
        type('1500'),
        type('1.5007'),
        type('1500,7'),
        type('1500.'),
        type('1500,705'),
      ],
      ['1.500', '15.007', '1.500,7', '1.500,', ''],
    );
    expect(parseSen(type('1500,70')), 150070);
  });

  test('takaran desimal: format dan parse × 1000', () {
    expect(
      [
        parseAmount('0,5'),
        parseAmount('1.5'),
        parseAmount('200'),
        parseAmount('1,2345'),
      ],
      [500, 1500, 200000, null],
    );
    expect(
      [formatAmount(500), formatAmount(200000), formatAmount(1250)],
      ['0,5', '200', '1,25'],
    );
  });

  for (final size in const [
    Size(960, 540),
    Size(1024, 600),
    Size(1000, 576),
    Size(1280, 800),
  ]) {
    testWidgets('layar modal dan BEP tanpa overflow di $size', (t) async {
      final db = (await t.runAsync(_seeded))!;
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const KasirApp(splashMinimum: Duration.zero),
        ),
      );
      await _settle(t);

      // Kasir tidak menampilkan kartu BEP harian.
      expect(find.textContaining('BEP harian'), findsNothing);
      expect(t.takeException(), isNull, reason: 'kasir');

      // Delivery: input ongkir muncul, total pelanggan tidak berubah.
      await _tap(t, find.text('Nasi Ayam Goreng').first);
      await _tap(t, find.text('Delivery'));
      expect(find.text('Kurir (wajib)'), findsOneWidget);
      expect(find.text('Ongkir dibayar pelanggan'), findsOneWidget);
      await _tap(t, find.text('Gojek'));
      expect(find.text('Bayar Rp20.000'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'delivery');
      await _tap(t, find.text('Dine in'));
      expect(find.text('Ongkir driver'), findsNothing);

      await openTool(t, 'BEP');
      expect(find.text('Laporan BEP'), findsOneWidget);
      expect(find.textContaining('Belum ada modal'), findsWidgets);
      // Pilih tanggal harus terbuka (awalnya 1 bulan depan) dan periode mundur sebulan.
      await _tap(t, find.text('Ganti tanggal'));
      expect(find.text('Laporan sampai sebelum tanggal'), findsOneWidget);
      expect(find.text('Periode laporan'), findsOneWidget);
      await _tap(t, find.text('Batal'));
      expect(t.takeException(), isNull, reason: 'pilih tanggal BEP');
      // Peringatan terkumpul di tombol Notifikasi, bukan banner yang menumpuk.
      await _tap(t, find.byTooltip('Notifikasi'));
      expect(find.text('Notification Center'), findsOneWidget);
      expect(find.textContaining('produk belum ada modal'), findsOneWidget);
      await _tap(t, find.byTooltip('Kembali'));
      expect(find.text('Notification Center'), findsNothing);
      expect(t.takeException(), isNull, reason: 'laporan');
      // Panel rincian bisa ditutup dan dibuka lagi (terbuka otomatis hanya di layar lebar).
      if (find.byTooltip('Tutup rincian').evaluate().isEmpty) {
        await _tap(t, find.text('Rincian'));
      }
      expect(find.byTooltip('Tutup rincian'), findsOneWidget);
      await _tap(t, find.byTooltip('Tutup rincian'));
      expect(find.byTooltip('Tutup rincian'), findsNothing);
      expect(
        find.text('Rincian'),
        findsOneWidget,
      ); // tombol untuk membukanya lagi
      for (final tab in [
        'Untung bersih',
        'Harian',
        'Arus kas',
        'Biaya per porsi',
        'Biaya bulanan',
      ]) {
        await _tap(t, find.text(tab).last);
        expect(t.takeException(), isNull, reason: 'tab $tab');
      }
      expect(
        find.text('Saldo berjalan'),
        findsNothing,
      ); // tab Delivery aktif, bukan Arus kas
      await _tap(t, find.text('Ringkasan').last);

      await _tap(t, find.text('Atur BEP'));
      expect(find.text('Tarif listrik PLN'), findsNothing);
      expect(find.text('Hari kerja per minggu'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'pengaturan bep');
      await _tap(t, find.text('Batal'));

      // BEP hanya laporan: tap baris produk tidak membuka form HPP.
      await _tap(t, find.text('Nasi Ayam Goreng').first);
      expect(find.text('Modal Nasi Ayam Goreng'), findsNothing);

      await openTool(t, 'Bahan');
      expect(find.text('Bahan'), findsWidgets);
      expect(find.text('Listrik alat'), findsNothing);
      expect(t.takeException(), isNull, reason: 'bahan');
      await _tap(t, find.text('Tambah'));
      expect(find.byType(PosFormPage), findsOneWidget); // tambah = halaman
      expect(find.text('Isi kemasan'), findsOneWidget); // bawaan: bahan baku
      expect(t.takeException(), isNull, reason: 'form bahan baku');
      await _tap(t, find.text('Batal'));
      // Tap baris = pratinjau di samping (bukan form); Ubah membuka halaman.
      await _tap(t, find.text('Gas').first);
      expect(find.byType(PosFormPage), findsNothing);
      expect(find.text('Cukup untuk'), findsOneWidget);
      await _tap(t, find.text('Ubah'));
      expect(find.byType(PosFormPage), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'form gas');
      await _tap(t, find.text('Batal'));

      // HPP diatur dari detail Produk.
      await _tap(t, find.text('Produk').first);
      await _tap(t, find.text('Nasi Ayam Goreng').first);
      expect(find.text('Ubah modal'), findsOneWidget);
      await _tap(t, find.text('Ubah modal'));
      expect(find.text('Modal Nasi Ayam Goreng'), findsOneWidget);
      expect(find.text('Modal Nasi Ayam Goreng'), findsOneWidget);
      // 7.000 + gas 110
      expect(
        find.descendant(
          of: find.byType(PosFormPage),
          matching: find.text('Rp7.110'),
        ),
        findsOneWidget,
      );
      expect(find.text('Bahan untuk 1 porsi'), findsOneWidget);
      // Regresi: centang bahan baku dengan takaran masih kosong tidak boleh crash.
      await _tap(t, find.byType(PosCheckbox).first);
      expect(t.takeException(), isNull, reason: 'takaran kosong');
      expect(find.text('Takaran'), findsOneWidget);
      // Takaran desimal: 0,5 g beras × Rp14.000/1.000 g = Rp7.
      await t.enterText(find.widgetWithText(TextFormField, 'Takaran'), '0,5');
      await _settle(t);
      expect(
        find.descendant(
          of: find.byType(PosFormPage),
          matching: find.text('Rp7'),
        ),
        findsOneWidget,
      );
      expect(t.takeException(), isNull, reason: 'hpp form');
      // Pencegah: Batal pada form yang sudah diubah bertanya dulu, dan tap di pojok halaman tidak menutupnya.
      await t.tapAt(const Offset(2, 2));
      await _settle(t);
      expect(find.text('Modal Nasi Ayam Goreng'), findsOneWidget);
      await _tap(t, find.text('Batal'));
      expect(find.text('Buang perubahan?'), findsOneWidget);
      await _tap(t, find.text('Buang'));
      expect(find.text('Modal Nasi Ayam Goreng'), findsNothing);
      expect(t.takeException(), isNull, reason: 'hpp dari produk');

      await openTool(t, 'Biaya');
      await _tap(t, find.text('Tambah biaya'));
      expect(find.text('Jenis biaya'), findsOneWidget);
      expect(find.text('Pembelian bahan (opsional)'), findsOneWidget);
      // Saran = bahan terdaftar, bukan produk jadi; tap = tertaut.
      expect(find.widgetWithText(PosChoiceChip, 'Beras'), findsOneWidget);
      expect(find.widgetWithText(PosChoiceChip, 'Es Teh'), findsNothing);
      await _tap(t, find.widgetWithText(PosChoiceChip, 'Gas'));
      expect(
        find.text('Jumlah'),
        findsOneWidget,
      ); // field unit muncul karena tertaut
      // Nominal otomatis = harga terakhir × jumlah, ikut jumlah selama belum diketik manual.
      expect(find.text('22.000'), findsOneWidget);
      await t.enterText(find.widgetWithText(TextFormField, 'Jumlah'), '2');
      await _settle(t);
      expect(find.text('44.000'), findsOneWidget);
      // Tagihan PLN dicatat seperti biaya bulanan lain, tanpa centang khusus.
      await _tap(
        t,
        find.descendant(
          of: find.byType(PosFormPage),
          matching: find.text('Biaya Bulanan'),
        ),
      );
      await t.enterText(
        find.widgetWithText(TextFormField, 'Nama bahan baku'),
        'Listrik PLN',
      );
      await _settle(t);
      expect(find.text('Ini tagihan listrik PLN bulanan'), findsNothing);
      expect(t.takeException(), isNull, reason: 'pengeluaran');
      await _tap(t, find.text('Batal'));
      await _tap(t, find.text('Buang')); // form sudah diisi: konfirmasi dulu

      await _tap(t, find.byType(ProfileButton));
      // BEP bukan tab Pengaturan (dan sekarang ada di Tools, bukan sidebar).
      expect(find.text('BEP'), findsNothing);
      expect(t.takeException(), isNull, reason: 'pengaturan');

      await _tap(t, find.text('Produk').first);
      // Tap baris yang sama menutup detail; buka hanya bila belum terbuka.
      if (find.text('Ubah stok').evaluate().isEmpty) {
        await _tap(t, find.text('Nasi Ayam Goreng').first);
      }
      await _tap(t, find.text('Ubah stok'));
      await t.enterText(
        find.widgetWithText(TextFormField, 'Jumlah stok baru'),
        '60',
      );
      await _settle(t);
      await _tap(t, find.text('Simpan'));
      await openTool(t, 'Biaya');
      expect(find.textContaining('Restok Nasi Ayam Goreng'), findsOneWidget);
      expect(t.takeException(), isNull, reason: 'restok auto pengeluaran');

      await t.pumpWidget(const SizedBox());
      unawaited(db.close());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
