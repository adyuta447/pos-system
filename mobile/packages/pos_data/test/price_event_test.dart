import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';

import 'downgrade.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late PosDatabase db;
  late LocalCatalogRepository catalog;
  late LocalPriceEventRepository events;
  late String product;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    catalog = LocalCatalogRepository(db);
    events = LocalPriceEventRepository(db);
    final cat = await catalog.saveCategory(name: 'Kopi');
    product = await catalog.saveProduct(
      ProductView(
        id: '',
        name: 'Kopi Susu',
        price: 18000,
        categoryId: cat,
        stock: 10,
      ),
      isNew: true,
    );
  });
  tearDown(() => db.close());

  Future<ProductView> priced() async => withEventPrice(
    (await catalog.watchProducts().first).single,
    eventPricesAt(await events.watch().first, DateTime.now()),
  );

  Future<String> save({
    String? id,
    int price = 15000,
    DateTime? endAt,
    String name = 'Lawan harga',
  }) => events.save(
    id: id,
    name: name,
    startAt: DateTime.now().subtract(const Duration(minutes: 1)),
    endAt: endAt,
    prices: {product: price},
  );

  test('menolak nama kosong, daftar kosong, minus, akhir sebelum mulai', () {
    expect(save(name: ' '), throwsArgumentError);
    expect(save(price: -1), throwsArgumentError);
    expect(save(endAt: DateTime(2000)), throwsArgumentError);
    expect(
      events.save(name: 'x', startAt: DateTime.now(), prices: const {}),
      throwsArgumentError,
    );
  });

  test(
    'simpan ulang mengganti daftar; edit harga normal tidak menggeser',
    () async {
      final id = await save();
      await save(id: id, price: 14000);
      expect((await events.watch().first).single.prices, {product: 14000});

      final p = (await catalog.watchProducts().first).single;
      await catalog.saveProduct(p.copyWith(price: 20000), isNew: false);
      var now = await priced();
      expect((now.price, now.normalPrice), (14000, 20000));

      await events.endNow(id);
      now = await priced();
      expect((now.price, now.normalPrice), (20000, null));
      expect((await events.watch().first).single.endAt, isNotNull);

      await events.delete(id);
      expect(await events.watch().first, isEmpty);
    },
  );

  test('checkout menyimpan snapshot harga normal dan potongan', () async {
    await save();
    final p = await priced();
    final trx = LocalTransactionRepository(db);
    final sold = await trx.checkout(
      Cart(
        items: [
          CartItem(
            productId: p.id,
            name: p.name,
            price: p.price,
            normalPrice: p.normalPrice,
            qty: 2,
            stock: p.stock,
          ),
        ],
      ),
      PaymentMethod.qrisManual,
    );
    expect((sold.total, sold.savings), (30000, 6000));
    final stored = (await trx.watchByDate(DateTime.now()).first).single;
    expect(stored.items.single.normalPrice, 18000);
    expect(stored.savings, 6000);
  });

  test('migrasi v14 -> v15: data lama tetap, kolom baru bawaan', () async {
    final dir = Directory.systemTemp.createTempSync('pos_v15_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/pos.sqlite');
    var fileDb = PosDatabase(NativeDatabase(file));
    final repo = LocalCatalogRepository(fileDb);
    await LocalSettingsRepository(fileDb)
        .save(const StoreSettings(storeName: 'Warung'));
    final cat = await repo.saveCategory(name: 'Lama');
    final id = await repo.saveProduct(
      ProductView(id: '', name: 'Teh', price: 5000, categoryId: cat, stock: 5),
      isNew: true,
    );
    await LocalTransactionRepository(fileDb).checkout(
      Cart(
        items: [
          CartItem(productId: id, name: 'Teh', price: 5000, qty: 1, stock: 5),
        ],
      ),
      PaymentMethod.qrisManual,
    );
    await repo.saveConsumable(
      const ConsumableView(
        id: '',
        name: 'Gas',
        kind: ConsumableKind.yieldBased,
        lastPrice: 22000,
        portionsPerUnit: 100,
      ),
    );
    await fileDb.close();

    fileDb = PosDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          if (raw.select('PRAGMA user_version').first.values.first ==
              PosDatabase.currentSchemaVersion) {
            dropToV14(raw);
          }
        },
      ),
    );
    addTearDown(fileDb.close);
    final s = await LocalSettingsRepository(fileDb).get();
    expect((s.storeName, s.showSavings), ('Warung', false));
    final trx = (await LocalTransactionRepository(
      fileDb,
    ).watchByDate(DateTime.now()).first).single;
    expect((trx.total, trx.savings), (5000, 0));
    final gas = (await LocalCatalogRepository(
      fileDb,
    ).watchConsumables().first).single;
    expect(
      (gas.name, gas.includedInRent, gas.monthlyQuota),
      ('Gas', false, null),
    );
    final upgraded = LocalPriceEventRepository(fileDb);
    await upgraded.save(
      name: 'Baru',
      startAt: DateTime.now(),
      prices: {id: 4000},
    );
    expect((await upgraded.watch().first).single.prices, {id: 4000});
  });
}
