// Simulasi toko 7 hari lewat layar, seperti dipakai pemilik. Jam app tetap jam asli; setiap
// "tutup toko" seluruh data digeser mundur satu hari, jadi besoknya benar-benar hari baru.
import 'dart:async';

import 'package:drift/drift.dart' show DriftSqlType, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/app/receipt_printer.dart';
import 'package:pos_kasir/app/whatsapp_sender.dart';
import 'package:pos_kasir/features/kasir/delivery_fields.dart';
import 'package:pos_kasir/main.dart';
import 'package:pos_ui/pos_ui.dart';

import 'helpers.dart';

/// Pengganti WhatsApp: mencatat chat yang dibuka, dan riwayatnya tetap disimpan app.
class _Wa extends WhatsappSender {
  _Wa(super.ref, this.sent);
  final List<(String, String)> sent;

  @override
  Future<bool> open(
    String phone,
    String message, {
    required WhatsappKind kind,
    String? transactionId,
    String? receiptNo,
    bool log = true,
    String? imagePath,
  }) async {
    sent.add((phone, message));
    if (log) {
      await ref
          .read(whatsappRepositoryProvider)
          .log(
            phone: phone,
            kind: kind,
            message: message,
            transactionId: transactionId,
            receiptNo: receiptNo,
          );
    }
    return true;
  }
}

/// Tutup toko: geser semua tanggal dan jam di database satu hari ke belakang.
Future<void> _nextDay(PosDatabase db) async {
  for (final table in db.allTables) {
    for (final c in table.$columns) {
      if (c.type == DriftSqlType.dateTime) {
        await db.customStatement(
          'UPDATE ${table.actualTableName} SET ${c.$name} = ${c.$name} - 86400 '
          'WHERE ${c.$name} IS NOT NULL',
        );
      }
    }
  }
  for (final t in ['transactions', 'expenses']) {
    await db.customStatement(
      "UPDATE $t SET business_date = date(business_date, '-1 day')",
    );
  }
  // Nomor struk memuat tanggal dan unik: tulis ulang dalam dua langkah agar tidak bentrok.
  await db.customStatement(
    "UPDATE transactions SET receipt_no = 'x' || receipt_no",
  );
  await db.customStatement(
    "UPDATE transactions SET receipt_no = 'INV-' || substr(business_date, 3, 2) "
    '|| substr(business_date, 6, 2) || substr(business_date, 9, 2) '
    '|| substr(receipt_no, -5)',
  );
  await db.customStatement(
    'UPDATE whatsapp_messages SET receipt_no = (SELECT receipt_no FROM transactions '
    'WHERE transactions.id = whatsapp_messages.transaction_id) '
    'WHERE transaction_id IS NOT NULL',
  );
  db.markTablesUpdated(db.allTables);
}

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await loadInter();
  });

  testWidgets('toko berjalan hari 1 sampai hari 7', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = PosDatabase(NativeDatabase.memory());
    final sent = <(String, String)>[];
    final catalog = LocalCatalogRepository(db);
    final transactions = LocalTransactionRepository(db);
    final expenses = LocalExpenseRepository(db);

    Future<T> query<T>(Future<T> Function() f) async =>
        (await t.runAsync(f)) as T;
    Future<List<TransactionView>> today() =>
        query(() => transactions.watchByDate(DateTime.now()).first);
    Future<ProductView> product(String name) async =>
        (await query(() => catalog.watchProducts().first))
            .singleWhere((p) => p.name == name);

    Future<void> tap(Finder f) => tapAndSettle(t, f);
    Future<void> text(String label) => tap(find.text(label).first);
    Future<void> type(String label, String value) async {
      await t.enterText(find.widgetWithText(TextFormField, label), value);
      await settle(t);
    }

    // Snackbar gagal cetak bisa menutupi tombol bawah.
    Future<void> clearSnack() async {
      messengerKey.currentState?.clearSnackBars();
      await settle(t);
    }

    Future<void> go(String menu) async {
      await clearSnack();
      if (toolPages.contains(menu)) return openTool(t, menu);
      await tap(
        find.descendant(of: find.byType(PosSidebar), matching: find.text(menu)),
      );
    }

    Future<void> addToCart(String name, [int qty = 1]) async {
      for (var i = 0; i < qty; i++) {
        await tap(find.widgetWithText(ProductTile, name));
      }
    }

    Future<void> payCash() async {
      await tap(find.textContaining('Bayar Rp'));
      await text('Uang pas');
      await text('Konfirmasi pembayaran');
      expect(find.text('Pembayaran berhasil'), findsOneWidget);
      await text('Transaksi baru');
      await clearSnack();
    }

    Future<void> addExpense(
      String category,
      String item,
      int amount, {
      bool nonCash = false,
    }) async {
      await go('Biaya');
      await text('Tambah biaya');
      await tap(find.byType(DropdownButtonFormField<String>));
      await tap(find.text(category).last);
      final field = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            const [
              'Nama bahan baku',
              'Keperluan operasional',
              'Keperluan logistik',
              'Jenis kemasan',
              'Keterangan item',
            ].contains(w.decoration?.labelText),
      );
      await t.enterText(field, item);
      await settle(t);
      await type('Nominal (Rp)', '$amount');
      if (nonCash) await tap(find.text('Non-tunai').last);
      await tap(find.widgetWithText(PosButton, 'Simpan'));
      await text('OK'); // popup "Biaya dicatat"
    }

    Future<void> openApp() async {
      await t.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            databaseProvider.overrideWithValue(db),
            whatsappSenderProvider.overrideWith((ref) => _Wa(ref, sent)),
          ],
          child: const KasirApp(splashMinimum: Duration.zero),
        ),
      );
      await settle(t);
    }

    /// Menulis langsung ke database dengan app tertutup, lalu app dibuka lagi.
    Future<void> whileClosed(Future<void> Function() f) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
      await t.runAsync(f);
      await openApp();
    }

    Future<void> endDay(int day) async {
      final list = await today();
      final done = list.where((x) => !x.isVoid);
      final costs = await query(
        () => expenses.watchByDate(DateTime.now()).first,
      );
      // ignore: avoid_print
      print(
        'HARI $day: transaksi=${done.length} void=${list.length - done.length} '
        'omzet=${done.fold(0, (s, x) => s + x.total)} '
        'biaya=${costs.fold(0, (s, e) => s + e.amount)}',
      );
      expect(t.takeException(), isNull, reason: 'hari $day');
      await go('Kasir');
      await whileClosed(() => _nextDay(db));
    }

    await openApp();

    // ===== HARI 1: setup toko, kategori + subkategori, jualan pertama, bayar sewa.
    expect(find.text('Setup awal'), findsOneWidget);
    await type('Nama toko', 'Ayam Bu Sri');
    for (var i = 0; i < 3; i++) {
      await text('Lanjut');
    }
    await text('Lewati');
    await type('Kategori', 'Paket Offline');
    await type('Nama produk', 'Nasi Ayam');
    await type('Harga', '20000');
    await type('Stok awal', '30');
    await text('Yuk, mulai jualan');
    expect(find.widgetWithText(ProductTile, 'Nasi Ayam'), findsOneWidget);

    // Sisa menu dan subkategori "Frozen" disiapkan lewat repository (form-nya sudah diuji
    // di subcategory_test), supaya cerita hari berikutnya fokus ke operasional.
    await whileClosed(() async {
      final online = await catalog.saveCategory(name: 'Paket Online');
      final frozen = await catalog.saveSubcategory(
        categoryId: online,
        name: 'Frozen',
      );
      await catalog.saveProduct(
        ProductView(
          id: '',
          name: 'Ayam Ungkep Frozen',
          price: 45000,
          categoryId: online,
          subcategoryId: frozen,
          stock: 5,
        ),
        isNew: true,
      );
      final first = (await catalog.watchCategories().first).firstWhere(
        (c) => c.name == 'Paket Offline',
      );
      await catalog.saveProduct(
        ProductView(
          id: '',
          name: 'Es Teh',
          price: 5000,
          categoryId: first.id,
          stock: 100,
        ),
        isNew: true,
      );
      for (final (name, hpp) in [
        ('Nasi Ayam', 9000),
        ('Es Teh', 1500),
        ('Ayam Ungkep Frozen', 28000),
      ]) {
        final p = (await catalog.watchProducts().first).firstWhere(
          (p) => p.name == name,
        );
        await catalog.saveProductCost(
          ProductCost(
            productId: p.id,
            direct: [DirectCost(name: 'Bahan', costPerPortion: hpp)],
          ),
        );
      }
    });
    await settle(t);
    // Filter kategori lalu subkategori di kasir.
    await tap(find.widgetWithText(CategoryChip, 'Paket Online'));
    await tap(find.widgetWithText(CategoryChip, 'Frozen'));
    expect(find.widgetWithText(ProductTile, 'Nasi Ayam'), findsNothing);
    await tap(find.widgetWithText(CategoryChip, 'Semua'));

    await addToCart('Nasi Ayam', 2);
    await addToCart('Es Teh', 2);
    await payCash(); // 50.000
    await addExpense('Operasional', 'Sewa lapak', 600000, nonCash: true);
    var day = await today();
    expect(day.single.total, 50000);
    await endDay(1);

    // ===== HARI 2: belanja pagi, jualan, satu pesanan delivery.
    expect(await today(), isEmpty, reason: 'hari baru mulai kosong');
    await addExpense('Bahan baku', 'Ayam 5 kg', 175000);
    await go('Kasir');
    await addToCart('Nasi Ayam', 3);
    await payCash(); // 60.000
    await addToCart('Nasi Ayam', 2);
    await text('Delivery');
    await text('Gojek');
    await t.enterText(
      find.descendant(
        of: find.byType(DeliveryFields),
        matching: find.byType(TextField),
      ),
      '12000',
    );
    await settle(t);
    await payCash(); // 52.000
    day = await today();
    expect(day.map((x) => x.total).toList()..sort(), [52000, 60000]);
    expect(day.first.receiptNo, endsWith('0002'));
    // Bayar sebelum memilih tipe pesanan: apakah tipe sebelumnya menempel?
    await addToCart('Es Teh');
    final sticky = find.text('Kurir (wajib)').evaluate().isNotEmpty;
    // ignore: avoid_print
    print('TEMUAN tipe pesanan Delivery menempel setelah bayar: $sticky');
    await text('Dine in');
    await payCash(); // 5.000
    await endDay(2);

    // ===== HARI 3: kompetitor turun harga, buat event (selalu punya tanggal selesai).
    await go('Event Harga');
    await text('Buat event');
    await type('Nama event', 'Lawan sebelah');
    await tap(find.widgetWithText(CategoryChip, 'Paket Offline'));
    await text('Pilih semua');
    await text('Potong %');
    await t.enterText(find.widgetWithText(TextField, 'Nilai'), '10');
    await text('Terapkan');
    await text('Simpan');
    expect(find.widgetWithText(PriceEventBadge, 'Aktif'), findsWidgets);
    await tap(find.byTooltip('Kembali ke Tools'));
    await go('Kasir');
    expect(find.textContaining('s/d '), findsWidgets);
    await addToCart('Nasi Ayam', 4);
    await addToCart('Es Teh', 4);
    await payCash(); // 4×18.000 + 4×4.500 = 90.000
    day = await today();
    expect(day.single.total, 90000);
    expect(
      (await product('Nasi Ayam')).price,
      20000,
      reason: 'harga normal tetap',
    );
    await endDay(3);
    // Pemilik memilih tanggal selesai seminggu lagi (default-nya malam itu juga).
    await whileClosed(
      () => db.customStatement(
        'UPDATE price_events SET end_at = end_at + 7 * 86400',
      ),
    );

    // ===== HARI 4: event masih jalan; salah input lalu void; frozen habis lalu restok.
    await addToCart('Nasi Ayam');
    expect(find.text('Bayar Rp18.000'), findsOneWidget);
    await payCash();
    await go('Riwayat');
    await tap(find.textContaining('INV-').first);
    await text('Void');
    await type('Alasan void', 'Salah input');
    await text('Void transaksi');
    await text('OK'); // popup "Transaksi di-void"
    expect(find.textContaining('Di-void'), findsOneWidget);
    final afterVoid = (await product('Nasi Ayam')).stock;
    expect(afterVoid, 30 - 2 - 3 - 2 - 4, reason: 'stok kembali setelah void');
    await go('Kasir');
    await addToCart('Ayam Ungkep Frozen', 6); // stok cuma 5
    expect(find.text('Bayar Rp225.000'), findsOneWidget);
    await payCash();
    expect(find.text('Habis'), findsOneWidget);
    await go('Produk');
    await text('Ayam Ungkep Frozen');
    await text('Ubah stok');
    await type('Jumlah stok baru', '10');
    await tap(find.widgetWithText(PosButton, 'Simpan'));
    expect((await product('Ayam Ungkep Frozen')).stock, 10);
    final restockCost = await query(
      () => expenses.watchByDate(DateTime.now()).first,
    );
    // ignore: avoid_print
    print(
      'TEMUAN restok otomatis mencatat biaya: '
      '${restockCost.map((e) => '${e.item}=${e.amount}').toList()}',
    );
    await endDay(4);

    // ===== HARI 5: pelanggan bayar QRIS, struk dikirim ke WhatsApp.
    await addToCart('Nasi Ayam', 2); // 36.000
    await tap(find.textContaining('Bayar Rp'));
    await tap(
      find.descendant(
        of: find.byType(PosSegmented),
        matching: find.text('QRIS'),
      ),
    );
    await text('Konfirmasi pembayaran');
    await text('Sudah');
    await text('Tutup'); // belum ada printer
    await text('Kirim struk ke WhatsApp');
    await t.enterText(find.byType(TextFormField), '081234567890');
    await text('Kirim');
    expect(sent.single.$1, '6281234567890');
    expect(sent.single.$2, contains('Rp36.000'));
    await text('Transaksi baru');
    await go('WhatsApp');
    expect(find.text('0812-3456-7890'), findsOneWidget);
    await go('Riwayat');
    expect(find.text('Rp36.000'), findsWidgets);
    await endDay(5);

    // ===== HARI 6: harga sebelah sudah normal, kembalikan harga.
    await go('Event Harga');
    await text('Lawan sebelah');
    await text('Kembalikan ke harga normal');
    expect(find.widgetWithText(PriceEventBadge, 'Selesai'), findsWidgets);
    await tap(find.byTooltip('Kembali ke Tools'));
    await go('Kasir');
    expect(find.textContaining('s/d '), findsNothing);
    await addToCart('Nasi Ayam', 2);
    await addToCart('Es Teh', 1);
    await payCash(); // 45.000
    day = await today();
    expect(day.single.total, 45000);
    await addExpense('Operasional', 'Gaji harian', 70000);
    await endDay(6);

    // ===== HARI 7: jualan terakhir, lalu cek laporan seminggu.
    await addToCart('Nasi Ayam', 5);
    await payCash(); // 100.000
    await go('Laporan');
    await text('7 hari');
    await go('BEP');
    expect(t.takeException(), isNull);

    final now = dateOnly(DateTime.now());
    final from = now.subtract(const Duration(days: 6));
    final week = await query(
      () => transactions.watchByDate(from, until: now).first,
    );
    final sales = SalesReport.build(week, from: from, to: now);
    final bep = await query(
      () => LocalBepRepository(db).periodReport(from, now),
    );
    final spent = await query(
      () => expenses.watchByDate(from, until: now).first,
    );
    // Hitungan tangan: 50 + (60+52+5) + 90 + 225 + 36 + 45 + 100 ribu; void 18 ribu tidak masuk.
    // Total termasuk ongkir 12.000 yang dibayar pelanggan.
    // ignore: avoid_print
    print(
      'MINGGU: transaksi=${sales.count} void=${sales.voidCount} omzet=${sales.sales} '
      'biayaKeluar=${spent.fold(0, (s, e) => s + e.amount)} '
      'penjualanBEP=${bep.totalSales} biayaVariabel=${bep.variableCost} '
      'biayaTetap=${bep.fixedExpenses} bepRupiah=${bep.bep.bepRupiah} '
      'bepHarian=${bep.dailyBepRupiah} untung bersih=${bep.profit}',
    );
    expect(sales.count, 9);
    expect(sales.voidCount, 1);
    expect(sales.sales, 663000);
    expect(bep.fixedExpenses, 670000); // sewa + gaji
    final days = {for (final x in week) dateOnly(x.createdAt)};
    expect(days.length, 7, reason: 'transaksi tersebar tujuh hari');

    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
