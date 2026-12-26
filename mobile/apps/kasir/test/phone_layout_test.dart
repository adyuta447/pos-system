import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_kasir/app/demo_seed.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/main.dart';
import 'package:pos_ui/pos_ui.dart';

import 'helpers.dart';

Future<PosDatabase> _boot(
  WidgetTester t, {
  Size size = const Size(360, 780),
  Future<void> Function(PosDatabase db)? seed,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = PosDatabase(NativeDatabase.memory());
  await t.runAsync(() async {
    await LocalSettingsRepository(
      db,
    ).save(const StoreSettings(setupDone: true, storeName: 'Warung Bu Sari'));
    await seed?.call(db);
  });
  await t.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: const KasirApp(splashMinimum: Duration.zero),
    ),
  );
  await settle(t);
  return db;
}

Future<void> _close(WidgetTester t, PosDatabase db) async {
  await t.pumpWidget(const SizedBox());
  unawaited(db.close());
  await t.pump(const Duration(seconds: 1));
}

Future<void> _twoProducts(PosDatabase db) async {
  final catalog = LocalCatalogRepository(db);
  final category = await catalog.saveCategory(name: 'Minum');
  for (final (name, price) in [('Es Teh', 5000), ('Kopi Susu Aren', 18000)]) {
    await catalog.saveProduct(
      ProductView(
        id: '',
        name: name,
        price: price,
        categoryId: category,
        stock: 50,
      ),
      isNew: true,
    );
  }
}

Finder _nav(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

/// Tanpa printer, dialog gagal cetak hanya muncul untuk QRIS.
Future<void> _paid(WidgetTester t, {bool qris = false}) async {
  await settle(t);
  expect(
    find.text('Struk gagal dicetak'),
    qris ? findsOneWidget : findsNothing,
  );
  if (qris) await tapAndSettle(t, find.widgetWithText(PosButton, 'Tutup'));
  expect(find.text('Pembayaran berhasil'), findsOneWidget);
}

Future<void> _back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await settle(t);
}

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await loadInter();
  });

  testWidgets('kasir 360dp: cari, keranjang, delivery, bayar tunai dan QRIS', (
    t,
  ) async {
    final db = await _boot(t, seed: _twoProducts);
    expect(find.byType(PosSidebar), findsNothing);
    expect(find.textContaining('Bayarin v'), findsNothing);
    expect(find.text('Lihat keranjang'), findsNothing);
    // Dua kolom di 360dp.
    final tiles = find.byType(ProductTile);
    expect(t.getTopLeft(tiles.at(0)).dy, t.getTopLeft(tiles.at(1)).dy);

    await t.enterText(find.byType(TextField), 'teh');
    await settle(t);
    expect(find.byType(ProductTile), findsOneWidget);
    await tapAndSettle(t, find.widgetWithText(ProductTile, 'Es Teh'));
    expect(find.text('1 item · Rp5.000'), findsOneWidget);

    await tapAndSettle(t, find.text('Lihat keranjang'));
    await tapAndSettle(
      t,
      find.descendant(
        of: find.byType(QtyStepper),
        matching: find.byIcon(LucideIcons.plus),
      ),
    );
    expect(find.text('Bayar Rp10.000'), findsOneWidget);
    await tapAndSettle(t, find.text('Delivery'));
    await t.enterText(find.widgetWithText(TextField, '0'), '3000');
    await tapAndSettle(t, find.text(deliveryCouriers.first));
    await tapAndSettle(t, find.text('Bayar Rp13.000'));

    expect(find.text('Pembayaran'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tapAndSettle(t, find.text('Uang pas'));
    await tapAndSettle(t, find.text('Konfirmasi pembayaran'));
    await _paid(t);
    await tapAndSettle(t, find.text('Transaksi baru'));
    // Kembali ke Kasir kosong: lembar keranjang ikut tertutup.
    expect(find.text('Pesanan baru'), findsNothing);
    expect(find.text('Lihat keranjang'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tapAndSettle(t, find.widgetWithText(ProductTile, 'Es Teh'));
    await tapAndSettle(t, find.text('Lihat keranjang'));
    // Tipe pesanan terakhir (Delivery) diingat keranjang.
    await tapAndSettle(t, find.text('Dine in'));
    await tapAndSettle(t, find.text('Bayar Rp5.000'));
    await tapAndSettle(t, find.text('QRIS'));
    await tapAndSettle(t, find.text('Konfirmasi pembayaran'));
    await tapAndSettle(t, find.text('Sudah'));
    await _paid(t, qris: true);
    await tapAndSettle(t, find.text('Transaksi baru'));
    expect(find.text('Lihat keranjang'), findsNothing);
    expect(t.takeException(), isNull);
    await _close(t, db);
  });

  testWidgets('teks 1,3x: tombol Bayar tetap utuh di 360dp', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final db = await _boot(t, seed: _twoProducts);
    await tapAndSettle(t, find.widgetWithText(ProductTile, 'Kopi Susu Aren'));
    await tapAndSettle(t, find.text('Lihat keranjang'));
    expect(t.takeException(), isNull, reason: 'lembar keranjang');
    final pay = find.widgetWithText(PosButton, 'Bayar Rp18.000');
    expect(pay, findsOneWidget);
    expect(t.getRect(pay).bottom, lessThanOrEqualTo(780));
    await tapAndSettle(t, pay);
    expect(
      t.getRect(find.text('Konfirmasi pembayaran')).bottom,
      lessThanOrEqualTo(780),
    );
    expect(t.takeException(), isNull);
    await _close(t, db);
  });

  testWidgets('semua halaman tanpa overflow, rincian, dan tombol kembali', (
    t,
  ) async {
    final now = DateTime.now();
    final db = await _boot(
      t,
      seed: (db) => seedDemoMonth(
        db,
        today: DateTime(now.year, now.month, now.day < 2 ? 2 : now.day),
      ),
    );
    void noError(String where) =>
        expect(t.takeException(), isNull, reason: where);
    noError('Kasir');

    for (final tab in ['Riwayat', 'Produk']) {
      await tapAndSettle(t, _nav(tab));
      noError(tab);
    }
    await openTool(t, 'Laporan');
    noError('Laporan');
    // Periode berisi data, lalu digulir sampai bawah supaya semua kartu ikut dibangun.
    await tapAndSettle(t, find.text('30 hari'));
    noError('Laporan 30 hari');
    await t.drag(find.byType(ListView).last, const Offset(0, -2000));
    await settle(t);
    noError('Laporan bawah');

    for (final page in ['Biaya', 'Bahan', 'BEP', 'Laporan', 'WhatsApp']) {
      await openTool(t, page);
      noError(page);
      // Kembali dari halaman Tools menuju daftarnya.
      await _back(t);
      expect(find.widgetWithText(MenuCard, page), findsOneWidget);
    }
    for (final page in ['Pengaturan']) {
      await tapAndSettle(t, _nav('Lainnya'));
      await tapAndSettle(t, find.text(page));
      noError(page);
      // Kembali dari halaman Lainnya menuju daftarnya.
      await _back(t);
      expect(find.text(page), findsOneWidget);
    }

    expect(find.textContaining('Bayarin v'), findsOneWidget);

    // Tab Pengaturan, termasuk Preview struk dengan tombol Tes cetak.
    await tapAndSettle(t, find.text('Pengaturan'));
    for (final tab in ['Toko', 'Pajak', 'Printer', 'Preview']) {
      await tapAndSettle(t, find.text(tab));
      noError('Pengaturan $tab');
    }
    expect(find.text('Tes cetak'), findsOneWidget);

    // Rincian jadi halaman penuh; kembali ke daftar, lalu ke tab sebelumnya.
    await tapAndSettle(t, _nav('Riwayat'));
    await tapAndSettle(t, _nav('Produk'));
    await tapAndSettle(t, find.text('Es Jeruk').first);
    expect(find.text('Rincian'), findsOneWidget);
    noError('rincian produk');
    await _back(t);
    expect(find.text('Rincian'), findsNothing);
    expect(find.text('Tambah'), findsOneWidget);
    await _back(t);
    expect(
      t.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );

    // Form selayar penuh; ada isian lalu kembali -> konfirmasi buang.
    await tapAndSettle(t, _nav('Produk'));
    await tapAndSettle(t, find.text('Tambah'));
    noError('form produk');
    await t.enterText(find.byType(TextFormField).first, 'Es Jeruk');
    await settle(t);
    await _back(t);
    expect(find.text('Buang perubahan?'), findsOneWidget);
    await _close(t, db);
  });

  testWidgets('keyboard tidak menutupi tombol di keranjang dan form', (
    t,
  ) async {
    final db = await _boot(t, seed: _twoProducts);
    void keyboard() => t.view.viewInsets = const FakeViewPadding(bottom: 320);
    Future<void> expectAbove(String button) async {
      await settle(t);
      expect(
        t.getRect(find.widgetWithText(PosButton, button)).bottom,
        lessThanOrEqualTo(780 - 320),
      );
      expect(t.takeException(), isNull, reason: button);
    }

    await tapAndSettle(t, find.widgetWithText(ProductTile, 'Es Teh'));
    await tapAndSettle(t, find.text('Lihat keranjang'));
    await tapAndSettle(t, find.text('Delivery'));
    keyboard();
    await expectAbove('Bayar Rp5.000');
    t.view.resetViewInsets();
    await tapAndSettle(t, find.byTooltip('Tutup keranjang'));

    await tapAndSettle(t, _nav('Produk'));
    await tapAndSettle(t, find.text('Tambah'));
    keyboard();
    await expectAbove('Simpan');
    await _close(t, db);
  });

  testWidgets('tablet 1280x800 tetap sidebar dan panel keranjang', (t) async {
    final db = await _boot(t, size: const Size(1280, 800), seed: _twoProducts);
    expect(find.byType(PosSidebar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Pesanan baru'), findsOneWidget);
    expect(find.text('Bayarin'), findsOneWidget);
    await tapAndSettle(t, find.byType(ProfileButton));
    expect(find.textContaining('Bayarin v'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _close(t, db);
  });
}
