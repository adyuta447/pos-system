import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late PosDatabase db;
  late LocalCatalogRepository catalog;
  late LocalTransactionRepository trx;
  late LocalSettingsRepository settings;
  late LocalExpenseRepository expense;
  late String catId;

  Future<ProductView> addProduct(
    String name, {
    int price = 10000,
    int stock = 10,
  }) async {
    final id = await catalog.saveProduct(
      ProductView(
        id: '',
        name: name,
        price: price,
        categoryId: catId,
        stock: stock,
      ),
      isNew: true,
    );
    return (await catalog.watchProducts().first).firstWhere((p) => p.id == id);
  }

  CartItem item(ProductView p, int qty) => CartItem(
    productId: p.id,
    name: p.name,
    price: p.price,
    qty: qty,
    stock: p.stock,
  );

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    catalog = LocalCatalogRepository(db);
    trx = LocalTransactionRepository(db);
    settings = LocalSettingsRepository(db);
    expense = LocalExpenseRepository(db);
    catId = await catalog.saveCategory(name: 'Kopi');
  });
  tearDown(() => db.close());

  test('transaksi, void, dan pengaturan juga tercatat di aktivitas', () async {
    final activity = LocalActivityRepository(db);
    final kopi = await addProduct('Kopi Susu', price: 22000, stock: 5);
    final sale = await trx.checkout(
      Cart(items: [item(kopi, 1)]),
      PaymentMethod.qrisManual,
    );
    await trx.voidTransaction(sale.id, 'salah input');
    await settings.save((await settings.get()).copyWith(storeName: 'Warung'));
    final log = await activity.watchRecent(limit: 3).first;
    expect(
      [for (final a in log) (a.entity.name, a.action.name)],
      [('settings', 'updated'), ('sale', 'updated'), ('sale', 'created')],
    );
    expect(log.last.title, '${sale.receiptNo} (Rp22.000)');
  });

  test('tambah, ubah, dan hapus tercatat di aktivitas, terbaru dulu', () async {
    final activity = LocalActivityRepository(db);
    // Kategori dari setUp tercatat juga.
    final product = await addProduct('Kopi Susu', price: 22000, stock: 5);
    await catalog.saveProduct(
      product.copyWith(name: 'Kopi Susu Gula'),
      isNew: false,
    );
    await expense.save(
      category: 'Gaji',
      item: 'Gaji harian',
      amount: 70000,
      source: ExpensePaymentSource.cash,
      date: DateTime.now(),
    );
    final e = (await expense.watchByDate(DateTime.now()).first).single;
    await expense.delete(e.id);
    await catalog.deleteProduct(product.id);

    final log = await activity.watchRecent().first;
    expect(
      [for (final a in log) (a.entity.name, a.action.name, a.title)],
      [
        ('product', 'deleted', 'Kopi Susu Gula'),
        ('expense', 'deleted', 'Gaji harian'),
        ('expense', 'created', 'Gaji harian'),
        ('product', 'updated', 'Kopi Susu Gula'),
        ('product', 'created', 'Kopi Susu'),
        ('category', 'created', 'Kopi'),
      ],
    );
    expect(log.every((a) => !a.seen), isTrue);
    await activity.markAllSeen();
    expect((await activity.watchRecent().first).every((a) => a.seen), isTrue);
    // Terbatas: hanya N terbaru.
    expect(await activity.watchRecent(limit: 2).first, hasLength(2));
    await activity.clearAll();
    expect(await activity.watchRecent().first, isEmpty);
  });

  test(
    'checkout saves sale, items and stock in one go with daily receipt numbers',
    () async {
      final kopi = await addProduct('Kopi Susu', price: 22000, stock: 5);
      final cart = Cart(
        items: [item(kopi, 2)],
        tax: const TaxSettings(enabled: true, name: 'PPN', rateBp: 1100),
      );
      final first = await trx.checkout(
        cart,
        PaymentMethod.cash,
        received: 50000,
      );
      expect(first.total, 48840); // 44000 + 11%
      expect(first.change, 1160);
      expect(first.receiptNo, matches(RegExp(r'^INV-\d{6}-0001$')));
      final second = await trx.checkout(cart, PaymentMethod.qrisManual);
      expect(second.receiptNo, endsWith('-0002'));
      expect(second.received, second.total);

      final stock = (await catalog.watchProducts().first).single.stock;
      expect(stock, 1);
      final moves = await catalog.watchMovements(kopi.id).first;
      expect(moves.map((m) => m.type), [
        StockMovementType.sale,
        StockMovementType.sale,
        StockMovementType.initial,
      ]);
      expect(moves.first.stockAfter, 1);

      final today = await trx.watchByDate(DateTime.now()).first;
      expect(today.map((t) => t.receiptNo), [
        second.receiptNo,
        first.receiptNo,
      ]);
      expect(today.last.items.single.name, 'Kopi Susu');
      expect(today.last.taxRateBp, 1100);
    },
  );

  test('out of stock rolls back the whole checkout', () async {
    final a = await addProduct('A', stock: 5);
    final b = await addProduct('B', stock: 1);
    final cart = Cart(items: [item(a, 2), item(b, 3)]);
    await expectLater(
      trx.checkout(cart, PaymentMethod.cash, received: 100000),
      throwsA(
        isA<OutOfStockException>().having(
          (e) => e.productId,
          'productId',
          b.id,
        ),
      ),
    );
    final products = await catalog.watchProducts().first;
    expect(products.firstWhere((p) => p.id == a.id).stock, 5); // A untouched
    expect(await trx.watchByDate(DateTime.now()).first, isEmpty);
    expect(
      (await catalog.watchMovements(a.id).first).length,
      1,
    ); // only the initial stock
  });

  test('diskon tersimpan dan mengurangi penjualan di laporan', () async {
    final a = await addProduct('A', price: 20000);
    final b = await addProduct('B', price: 10000);
    final cart = Cart(
      items: [item(a, 1), item(b, 1)],
      discount: (mode: BatchMode.cutPercent, value: 10),
    );
    final sale = await trx.checkout(cart, PaymentMethod.cash, received: 27000);
    expect((sale.subtotal, sale.discount, sale.total), (30000, 3000, 27000));

    final now = DateTime.now();
    final stored = (await trx.watchByDate(now).first).single;
    expect((stored.subtotal, stored.discount), (30000, 3000));
    final sales = SalesReport.build([stored], from: now, to: now);
    expect(
      {for (final p in sales.topProducts) p.name: p.amount},
      {'A': 18000, 'B': 9000},
    );
    final bep = await LocalBepRepository(db).monthReport(now);
    expect(bep.totalSales, 27000);

    await expectLater(
      () => trx.checkout(
        cart.copyWith(discount: (mode: BatchMode.cutAmount, value: -1)),
        PaymentMethod.qrisManual,
      ),
      throwsArgumentError,
    );
  });

  test('cash below the total is refused', () async {
    final a = await addProduct('A');
    expect(
      () => trx.checkout(
        Cart(items: [item(a, 1)]),
        PaymentMethod.cash,
        received: 9999,
      ),
      throwsArgumentError,
    );
  });

  test('void keeps the sale, marks it void and returns the stock', () async {
    final a = await addProduct('A', stock: 4);
    final sale = await trx.checkout(
      Cart(items: [item(a, 3)]),
      PaymentMethod.qrisManual,
    );
    await trx.voidTransaction(sale.id, 'Salah input');
    final t = (await trx.watchByDate(DateTime.now()).first).single;
    expect(t.isVoid, isTrue);
    expect(t.voidReason, 'Salah input');
    expect((await catalog.watchProducts().first).single.stock, 4);
    expect(() => trx.voidTransaction(sale.id, 'lagi'), throwsStateError);
  });

  test(
    'product names are unique; sold products can only be deactivated',
    () async {
      final a = await addProduct('Americano');
      expect(
        () => addProduct(' americano '),
        throwsA(isA<DuplicateNameException>()),
      );
      await catalog.saveProduct(
        a.copyWith(price: 19000),
        isNew: false,
      ); // editing itself is fine

      await trx.checkout(Cart(items: [item(a, 1)]), PaymentMethod.qrisManual);
      final sold = (await catalog.watchProducts().first).single;
      expect(sold.hasSales, isTrue);
      expect(() => catalog.deleteProduct(a.id), throwsStateError);
      await catalog.setProductActive(a.id, false);
      expect((await catalog.watchProducts().first).single.active, isFalse);

      final fresh = await addProduct('Teh');
      await catalog.deleteProduct(fresh.id);
      expect((await catalog.watchProducts().first).map((p) => p.name), [
        'Americano',
      ]);
    },
  );

  test('manual stock adjustment is logged with its reason', () async {
    final a = await addProduct('A', stock: 10);
    await catalog.adjustStock(
      a.id,
      newStock: 7,
      reason: StockMovementType.damaged,
      note: 'Jatuh',
    );
    final m = (await catalog.watchMovements(a.id).first).first;
    expect(m.type, StockMovementType.damaged);
    expect(m.qtyChange, -3);
    expect(m.stockAfter, 7);
    expect(m.note, 'Jatuh');
    expect(
      () => catalog.adjustStock(
        a.id,
        newStock: -1,
        reason: StockMovementType.other,
      ),
      throwsArgumentError,
    );
  });

  test('settings round-trip, including tax, paper and user', () async {
    expect((await settings.get()).setupDone, isFalse);
    const s = StoreSettings(
      setupDone: true,
      storeName: 'Kopi Laris',
      receiptPrefix: 'KL',
      dailyReset: false,
      tax: TaxSettings(
        enabled: true,
        name: 'PB1',
        rateBp: 1000,
        inclusive: true,
      ),
      paper: PaperWidth.mm80,
      userName: 'Rina',
    );
    await settings.save(s);
    expect(await settings.get(), s);

    final a = await addProduct('A');
    final sale = await trx.checkout(
      Cart(items: [item(a, 1)]),
      PaymentMethod.qrisManual,
    );
    expect(sale.receiptNo, 'KL-000001');
  });

  test(
    'expense save, edit, date filter and soft delete work as expected',
    () async {
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));

      expect(
        () => expense.save(
          category: '  ',
          amount: 10000,
          source: ExpensePaymentSource.cash,
          date: today,
        ),
        throwsArgumentError,
      );
      expect(
        () => expense.save(
          category: 'Logistik',
          amount: 0,
          source: ExpensePaymentSource.cash,
          date: today,
        ),
        throwsArgumentError,
      );

      final id = await expense.save(
        category: 'Bahan baku',
        amount: 50000,
        source: ExpensePaymentSource.cash,
        date: today,
        note: 'Es batu 2 bal',
      );
      await expense.save(
        category: 'Logistik',
        amount: 15000,
        source: ExpensePaymentSource.nonCash,
        date: yesterday,
      );

      var todayList = await expense.watchByDate(today).first;
      expect(todayList, hasLength(1));
      expect(todayList.single.category, 'Bahan baku');
      expect(todayList.single.amount, 50000);
      expect(todayList.single.source, ExpensePaymentSource.cash);
      expect(todayList.single.note, 'Es batu 2 bal');

      await expense.save(
        id: id,
        category: 'Operasional',
        amount: 55000,
        source: ExpensePaymentSource.nonCash,
        date: today,
      );
      todayList = await expense.watchByDate(today).first;
      expect(todayList.single.category, 'Operasional');
      expect(todayList.single.amount, 55000);
      expect(todayList.single.note, isNull);

      await expense.delete(id);
      expect(await expense.watchByDate(today).first, isEmpty);
      expect(
        (await expense.watchByDate(yesterday).first).single.category,
        'Logistik',
      );
    },
  );

  test('WhatsApp messages are logged newest first', () async {
    final wa = LocalWhatsappRepository(db);
    await wa.log(
      phone: '6281111111111',
      kind: WhatsappKind.receipt,
      message: 'a',
      receiptNo: 'INV-1',
    );
    await wa.log(
      phone: '6282222222222',
      kind: WhatsappKind.broadcast,
      message: 'b',
    );
    final all = await wa.watch().first;
    expect(all.map((m) => m.phone), ['6282222222222', '6281111111111']);
    expect(all.last.receiptNo, 'INV-1');
    expect(all.first.kind, WhatsappKind.broadcast);
  });

  test('a v7 database upgrades with the WhatsApp table and QRIS column and keeps its data', () async {
    final dir = Directory.systemTemp.createTempSync('pos_migration_wa');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/pos.sqlite');

    final old = PosDatabase(NativeDatabase(file));
    await LocalCatalogRepository(old).saveCategory(name: 'Lama');
    await old.customStatement('DROP TABLE subcategories');
    await old.customStatement(
      'ALTER TABLE products DROP COLUMN subcategory_id',
    );
    await old.customStatement('DROP TABLE whatsapp_messages');
    await old.customStatement('DROP TABLE activity_log');
    await old.customStatement(
      'ALTER TABLE store_settings DROP COLUMN qris_image_path',
    );
    await old.customStatement(
      'ALTER TABLE store_settings DROP COLUMN color_scheme',
    );
    await old.customStatement(
      'ALTER TABLE store_settings DROP COLUMN custom_couriers',
    );
    await old.customStatement(
      'ALTER TABLE transactions DROP COLUMN delivery_fee_charged',
    );
    await old.customStatement('DROP TABLE price_event_items');
    await old.customStatement('DROP TABLE price_events');
    await old.customStatement(
      'ALTER TABLE transaction_items DROP COLUMN normal_price',
    );
    await old.customStatement(
      'ALTER TABLE store_settings DROP COLUMN show_savings',
    );
    await old.customStatement(
      'ALTER TABLE store_settings DROP COLUMN work_days_per_week',
    );
    await old.customStatement(
      'ALTER TABLE store_settings DROP COLUMN closed_dates',
    );
    await old.customStatement(
      'ALTER TABLE consumables DROP COLUMN included_in_rent',
    );
    await old.customStatement(
      'ALTER TABLE consumables DROP COLUMN monthly_quota',
    );
    await old.customStatement('ALTER TABLE transactions DROP COLUMN discount');
    await old.customStatement('PRAGMA user_version = 7');
    await old.close();

    final upgraded = PosDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(
      (await LocalCatalogRepository(
        upgraded,
      ).watchCategories().first).single.name,
      'Lama',
    );
    final wa = LocalWhatsappRepository(upgraded);
    await wa.log(
      phone: '6281111111111',
      kind: WhatsappKind.receipt,
      message: 'a',
    );
    expect((await wa.watch().first).length, 1);
  });

  test('custom couriers are saved with the store settings', () async {
    expect((await settings.get()).customCouriers, isEmpty);
    await settings.save(
      (await settings.get()).copyWith(
        customCouriers: ['Kurir Toko', 'Bhinneka'],
      ),
    );
    expect((await settings.get()).customCouriers, ['Kurir Toko', 'Bhinneka']);
  });

  test('QRIS image path is saved with the store settings', () async {
    await settings.save(
      (await settings.get()).copyWith(qrisImagePath: '/data/images/qris.png'),
    );
    expect((await settings.get()).qrisImagePath, '/data/images/qris.png');
    await settings.save((await settings.get()).copyWith(qrisImagePath: null));
    expect((await settings.get()).qrisImagePath, isNull);
  });

  test('watchByDate with until covers the whole inclusive range', () async {
    final kopi = await addProduct('Kopi Susu', price: 20000);
    await trx.checkout(
      Cart(items: [item(kopi, 1)]),
      PaymentMethod.cash,
      received: 20000,
    );
    final today = DateTime.now();
    final from = DateTime(today.year, today.month, today.day - 6);
    expect(await trx.watchByDate(from, until: today).first, hasLength(1));
    expect(
      await trx
          .watchByDate(
            from,
            until: DateTime(today.year, today.month, today.day - 1),
          )
          .first,
      isEmpty,
    );
    expect(await trx.watchByDate(today).first, hasLength(1));
  });
}
