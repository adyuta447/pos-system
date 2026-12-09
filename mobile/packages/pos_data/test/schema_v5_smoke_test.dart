// Smoke test mobile-dev untuk skema v5 (HPP, bahan habis pakai, migrasi). Tes BEP lengkap
// milik tester ada di file bep_*.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';

import 'downgrade.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('HPP golden lewat repository', () {
    late PosDatabase db;
    late LocalCatalogRepository catalog;
    late LocalTransactionRepository trx;
    late LocalExpenseRepository expense;
    late LocalBepRepository bep;
    late String catId;

    setUp(() async {
      db = PosDatabase(NativeDatabase.memory());
      catalog = LocalCatalogRepository(db);
      trx = LocalTransactionRepository(db);
      expense = LocalExpenseRepository(db);
      bep = LocalBepRepository(db);
      catId = await catalog.saveCategory(name: 'Makanan');
    });
    tearDown(() => db.close());

    Future<(String, String, String, String)> nasiAyam() async {
      final productId = await catalog.saveProduct(
        ProductView(
          id: '',
          name: 'Nasi Ayam Goreng',
          price: 20000,
          categoryId: catId,
          stock: 50,
        ),
        isNew: true,
      );
      final minyak = await catalog.saveConsumable(
        const ConsumableView(
          id: '',
          name: 'Minyak',
          kind: ConsumableKind.yieldBased,
          lastPrice: 36000,
          portionsPerUnit: 150,
        ),
      );
      final gas = await catalog.saveConsumable(
        ConsumableView(
          id: '',
          name: 'Gas',
          kind: ConsumableKind.yieldBased,
          lastPrice: 22000,
          portionsPerUnit: portionsPerUnit(usesPerUnit: 5, portionsPerUse: 40),
        ),
      );
      final rice = await catalog.saveConsumable(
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
      // Bahan baku bersama: 120 g × Rp14.000 / 1.000 g = 1.680.
      final beras = await catalog.saveConsumable(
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
          productId: productId,
          direct: const [
            DirectCost(name: 'Ayam', costPerPortion: 7000),
            DirectCost(name: 'Bumbu', costPerPortion: 800),
            DirectCost(name: 'Kemasan', costPerPortion: 1200),
          ],
          consumables: [
            ConsumableLink(consumableId: minyak),
            ConsumableLink(consumableId: gas),
            ConsumableLink(consumableId: rice),
            ConsumableLink(
              consumableId: beras,
              weight: 120 * ingredientAmountScale,
            ),
          ],
        ),
      );
      return (productId, minyak, gas, rice);
    }

    Future<ProductView> product(String id) async =>
        (await catalog.watchProducts().first).firstWhere((p) => p.id == id);

    test('produk tanpa komponen = HPP belum diatur, golden = 11.056', () async {
      final other = await catalog.saveProduct(
        ProductView(
          id: '',
          name: 'Es Teh',
          price: 5000,
          categoryId: catId,
          stock: 5,
        ),
        isNew: true,
      );
      expect((await product(other)).hpp, isNull);
      final (id, _, _, _) = await nasiAyam();
      expect((await product(id)).hpp, 11056);
      final cost = await catalog.watchProductCost(id).first;
      expect(cost.direct, hasLength(3));
      expect(cost.consumables, hasLength(4));
    });

    test(
      'checkout menyimpan snapshot HPP; edit HPP tidak mengubah item lama',
      () async {
        final (id, _, _, _) = await nasiAyam();
        final p = await product(id);
        final cart = Cart(
          items: [
            CartItem(
              productId: id,
              name: p.name,
              price: p.price,
              qty: 2,
              stock: p.stock,
            ),
          ],
        );
        final sale = await trx.checkout(cart, PaymentMethod.qrisManual);
        expect(sale.items.single.hpp, 11056);

        await catalog.saveProductCost(
          ProductCost(
            productId: id,
            direct: const [DirectCost(name: 'Ayam', costPerPortion: 9000)],
          ),
        );
        expect((await product(id)).hpp, 9000);
        final stored =
            (await trx.watchByDate(DateTime.now()).first).single.items.single;
        expect(stored.hpp, 11056);
      },
    );

    test('pembelian gas terbaru memperbarui harga terakhir dan HPP', () async {
      final (id, _, gas, _) = await nasiAyam();
      await expense.save(
        category: 'Bahan baku',
        amount: 50000,
        qty: 2,
        source: ExpensePaymentSource.cash,
        date: DateTime.now(),
        item: 'Gas',
        consumableId: gas,
      );
      final c = (await catalog.watchConsumables().first).firstWhere(
        (c) => c.id == gas,
      );
      expect(c.lastPrice, 25000);
      // Gas 25.000 / 200 = 125 (dulu 110).
      expect((await product(id)).hpp, 11056 - 110 + 125);
      // Pembelian lama tidak menimpa harga terbaru.
      await expense.save(
        category: 'Bahan baku',
        amount: 10000,
        source: ExpensePaymentSource.cash,
        date: DateTime.now().subtract(const Duration(days: 40)),
        consumableId: gas,
      );
      final after = (await catalog.watchConsumables().first).firstWhere(
        (c) => c.id == gas,
      );
      expect(after.lastPrice, 25000);
      final saved = (await expense.watchByDate(DateTime.now()).first).single;
      expect(saved.costType, CostType.variable);
      expect(saved.qty, 2);
    });

    test('ongkir delivery: ditagih ke pelanggan, ikut total, BEP produk tidak berubah, void membuangnya', () async {
      final (id, _, _, _) = await nasiAyam();
      final p = await product(id);
      Cart cart(int qty, {int? fee, String? courier = 'Gojek'}) => Cart(
        orderType: deliveryOrderType,
        deliveryCourier: courier,
        deliveryFee: fee,
        items: [
          CartItem(
            productId: id,
            name: p.name,
            price: p.price,
            qty: qty,
            stock: p.stock,
          ),
        ],
      );
      Future<TransactionView> order(int qty, int fee) =>
          trx.checkout(cart(qty, fee: fee), PaymentMethod.qrisManual);
      // Kurir dan ongkir wajib untuk pesanan delivery.
      expect(
        () => trx.checkout(
          cart(1, fee: 5000, courier: null),
          PaymentMethod.qrisManual,
        ),
        throwsArgumentError,
      );
      expect(
        () => trx.checkout(cart(1), PaymentMethod.qrisManual),
        throwsArgumentError,
      );
      // Uang tunai harus menutup ongkir juga.
      expect(
        () => trx.checkout(
          cart(1, fee: 5000),
          PaymentMethod.cash,
          received: p.price,
        ),
        throwsArgumentError,
      );
      final before = await bep.monthReport(DateTime.now());
      // Golden: Gojek 12.000, Grab 9.000, Gojek gratis ongkir.
      final a = await order(3, 12000);
      final b = await trx.checkout(
        cart(1, fee: 9000, courier: 'Grab'),
        PaymentMethod.qrisManual,
      );
      await order(1, 0);
      expect(a.total, 72000); // 3 x 20.000 + ongkir 12.000
      expect(a.subtotal, 60000);
      expect(a.deliveryCharge, 12000);

      final r = await bep.monthReport(DateTime.now());
      expect(r.deliveries, hasLength(3));
      expect(r.deliveries.first.foodTotal, 60000); // tanpa ongkir
      expect(r.deliveryFeeTotal, 21000);
      expect(r.deliveryFeeAverage, 7000);
      expect(r.deliveryFeeByCourier, {'Gojek': 12000, 'Grab': 9000});
      expect(r.deliveryFeeMissing, 0);
      expect(r.cashOut, before.cashOut);
      expect(r.variableCost, before.variableCost + 5 * 11056); // hanya HPP
      expect(await trx.recentDeliveryFees(), [0, 9000, 12000]);

      // Ongkir yang sudah ditagih tidak bisa diubah, kurir masih bisa.
      await trx.setDelivery(b.id, fee: 1, courier: 'Maxim');
      final after = (await trx.watchByDate(DateTime.now()).first).firstWhere(
        (t) => t.id == b.id,
      );
      expect((after.deliveryFee, after.deliveryCourier), (9000, 'Maxim'));

      await trx.voidTransaction(a.id, 'batal');
      expect((await bep.monthReport(DateTime.now())).deliveryFeeTotal, 9000);
      expect(() => trx.setDelivery(a.id, fee: 1), throwsStateError);
    });

    test(
      'porsi nyata per tabung dari penjualan di antara dua pembelian',
      () async {
        final (id, _, gas, _) = await nasiAyam();
        final p = await product(id);
        final today = DateTime.now();
        Future<void> buy(DateTime d, {int qty = 1}) => expense.save(
          category: 'Bahan baku',
          amount: 22000 * qty,
          qty: qty,
          source: ExpensePaymentSource.cash,
          date: d,
          consumableId: gas,
        );
        await buy(today);
        expect(
          await catalog.measuredPortionsPerUnit(gas),
          isNull,
        ); // baru 1 pembelian
        await trx.checkout(
          Cart(
            items: [
              CartItem(
                productId: id,
                name: p.name,
                price: p.price,
                qty: 30,
                stock: p.stock,
              ),
            ],
          ),
          PaymentMethod.qrisManual,
        );
        await buy(today.add(const Duration(days: 1)));
        final m = await catalog.measuredPortionsPerUnit(gas);
        expect((m?.portions, m?.units), (30, 1));
      },
    );

    test('penjualan sebelum HPP diatur bisa diberi HPP sekarang, snapshot lama aman', () async {
      final teh = await catalog.saveProduct(
        ProductView(
          id: '',
          name: 'Es Teh',
          price: 5000,
          categoryId: catId,
          stock: 20,
        ),
        isNew: true,
      );
      final p = await product(teh);
      Cart cart(int qty) => Cart(
        items: [
          CartItem(
            productId: teh,
            name: p.name,
            price: p.price,
            qty: qty,
            stock: p.stock,
          ),
        ],
      );
      await trx.checkout(cart(2), PaymentMethod.qrisManual); // belum ada HPP
      await catalog.saveProductCost(
        ProductCost(
          productId: teh,
          direct: const [DirectCost(name: 'Teh', costPerPortion: 1000)],
        ),
      );
      await trx.checkout(cart(1), PaymentMethod.qrisManual); // snapshot 1.000
      await catalog.saveProductCost(
        ProductCost(
          productId: teh,
          direct: const [DirectCost(name: 'Teh', costPerPortion: 1500)],
        ),
      );
      expect((await bep.monthReport(DateTime.now())).salesWithHpp, 5000);
      expect(await bep.applyCurrentHppToUnsnapshotted(), 1);
      final r = await bep.monthReport(DateTime.now());
      expect(r.salesWithHpp, 15000);
      expect(r.variableCost, 1000 + 2 * 1500); // snapshot lama tetap 1.000
      expect(await bep.applyCurrentHppToUnsnapshotted(), 0);
    });

    test('hapus bahan menghapus tautan dan menghitung ulang HPP', () async {
      final (id, minyak, _, _) = await nasiAyam();
      await catalog.deleteConsumable(minyak);
      expect((await product(id)).hpp, 11056 - 240);
    });

    test('laporan bulan: golden BEP dari data tersimpan', () async {
      final (id, _, _, _) = await nasiAyam();
      final p = await product(id);
      final today = DateTime.now();
      for (final amount in [2500000, 4000000, 350000, 250000, 300000]) {
        await expense.save(
          category: 'Operasional',
          amount: amount,
          source: ExpensePaymentSource.nonCash,
          date: today,
        );
      }
      await expense.save(
        category: 'Bahan baku',
        amount: 999000,
        source: ExpensePaymentSource.cash,
        date: today,
      );
      final cart = Cart(
        items: [
          CartItem(
            productId: id,
            name: p.name,
            price: p.price,
            qty: 10,
            stock: p.stock,
          ),
        ],
      );
      await trx.checkout(cart, PaymentMethod.cash, received: 200000);
      final r = await bep.monthReport(today);
      expect(r.fixedCost, 7400000);
      expect(r.cashOut, 7400000 + 999000);
      expect(r.salesWithHpp, 200000);
      expect(r.variableCost, 110560);
      final row = r.products.single;
      expect(row.bepUnits, 828);
      // Hari buka mengikuti kalender bulan ini (6 hari kerja), bukan angka tetap 26.
      expect(
        r.daysOpen,
        openDaysBetween(DateTime(today.year, today.month), endOfMonth(today)),
      );
      expect(row.bepUnitsPerDay, perDay(828, r.daysOpen));
    });
  });

  test('migrasi v5 -> v6: takaran bahan baku dikali 1000, HPP tetap', () async {
    final dir = await Directory.systemTemp.createTemp('pos_v6_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/pos.sqlite');
    var db = PosDatabase(NativeDatabase(file));
    final catalog = LocalCatalogRepository(db);
    final cat = await catalog.saveCategory(name: 'Makanan');
    final nasi = await catalog.saveProduct(
      ProductView(
        id: '',
        name: 'Nasi',
        price: 10000,
        categoryId: cat,
        stock: 1,
      ),
      isNew: true,
    );
    final beras = await catalog.saveConsumable(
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
        consumables: [
          ConsumableLink(
            consumableId: beras,
            weight: 120 * ingredientAmountScale,
          ),
        ],
      ),
    );
    await db.close();
    // Kembalikan ke bentuk v5: takaran bilangan bulat (120 g).
    db = PosDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          if (raw.select('PRAGMA user_version').first.values.first !=
              PosDatabase.currentSchemaVersion) {
            return;
          }
          dropToV14(raw);
          raw.execute('DROP TABLE subcategories');
          raw.execute('ALTER TABLE products DROP COLUMN subcategory_id');
          raw.execute('ALTER TABLE store_settings DROP COLUMN brand_color');
          raw.execute('UPDATE product_consumables SET weight = weight / 1000');
          raw.execute('ALTER TABLE store_settings DROP COLUMN custom_couriers');
          raw.execute(
            'ALTER TABLE transactions DROP COLUMN delivery_fee_charged',
          );
          raw.execute('ALTER TABLE store_settings DROP COLUMN color_scheme');
          raw.execute('ALTER TABLE store_settings DROP COLUMN qris_image_path');
          raw.execute('DROP TABLE whatsapp_messages');
          raw.execute('DROP TABLE activity_log');
          raw.execute('PRAGMA user_version = 5');
        },
      ),
    );
    final cost = await LocalCatalogRepository(db).watchProductCost(nasi).first;
    expect(cost.consumables.single.weight, 120000);
    expect(
      (await LocalCatalogRepository(db).watchProducts().first).single.hpp,
      1680,
    );
    await db.close();
  });

  test('migrasi v6 -> v7: kolom warna merek, pengaturan lama tetap', () async {
    final dir = await Directory.systemTemp.createTemp('pos_v7_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/pos.sqlite');
    var db = PosDatabase(NativeDatabase(file));
    final settings = LocalSettingsRepository(db);
    await settings.save((await settings.get()).copyWith(storeName: 'Warung'));
    await db.close();
    db = PosDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          if (raw.select('PRAGMA user_version').first.values.first !=
              PosDatabase.currentSchemaVersion) {
            return;
          }
          dropToV14(raw);
          raw.execute('DROP TABLE subcategories');
          raw.execute('ALTER TABLE products DROP COLUMN subcategory_id');
          raw.execute('ALTER TABLE store_settings DROP COLUMN brand_color');
          raw.execute('ALTER TABLE store_settings DROP COLUMN custom_couriers');
          raw.execute(
            'ALTER TABLE transactions DROP COLUMN delivery_fee_charged',
          );
          raw.execute('ALTER TABLE store_settings DROP COLUMN color_scheme');
          raw.execute('ALTER TABLE store_settings DROP COLUMN qris_image_path');
          raw.execute('DROP TABLE whatsapp_messages');
          raw.execute('DROP TABLE activity_log');
          raw.execute('PRAGMA user_version = 6');
        },
      ),
    );
    final repo = LocalSettingsRepository(db);
    final s = await repo.get();
    expect((s.storeName, s.brandColor), ('Warung', null));
    await repo.save(s.copyWith(brandColor: 0xFF1F4E79));
    expect((await repo.get()).brandColor, 0xFF1F4E79);
    expect(
      (await repo.get()).colorScheme,
      'warm',
    ); // kolom baru v10: bawaan Hangat
    await repo.save((await repo.get()).copyWith(colorScheme: 'dark'));
    expect((await repo.get()).colorScheme, 'dark');
    await db.close();
  });

  test('migrasi v4 -> v5 mempertahankan baris lama', () async {
    final dir = await Directory.systemTemp.createTemp('pos_v5_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/pos.sqlite');

    // Buat DB versi terbaru, isi data, lalu turunkan ke bentuk v4 secara manual.
    var db = PosDatabase(NativeDatabase(file));
    final catalog = LocalCatalogRepository(db);
    final cat = await catalog.saveCategory(name: 'Kopi');
    await catalog.saveProduct(
      ProductView(
        id: '',
        name: 'Kopi Susu',
        price: 18000,
        categoryId: cat,
        stock: 3,
      ),
      isNew: true,
    );
    await db.close();

    db = PosDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          if (raw.select('PRAGMA user_version').first.values.first !=
              PosDatabase.currentSchemaVersion) {
            return;
          }
          dropToV14(raw);
          raw.execute('DROP TABLE subcategories');
          raw.execute('ALTER TABLE products DROP COLUMN subcategory_id');
          raw.execute('DROP TABLE product_consumables');
          raw.execute('DROP TABLE product_cost_components');
          raw.execute('DROP TABLE consumables');
          for (final (table, col) in [
            ('products', 'hpp'),
            ('transaction_items', 'hpp'),
            ('transactions', 'delivery_fee'),
            ('transactions', 'delivery_courier'),
            ('transactions', 'delivery_fee_source'),
            ('transactions', 'delivery_fee_charged'),
            ('expenses', 'cost_type'),
            ('expenses', 'consumable_id'),
            ('expenses', 'qty'),
            ('expenses', 'is_pln_bill'),
            ('store_settings', 'pln_tariff_sen'),
            ('store_settings', 'days_open_per_month'),
            ('store_settings', 'brand_color'),
          ]) {
            raw.execute('ALTER TABLE $table DROP COLUMN $col');
          }
          for (final (id, category) in [
            ('e1', 'Bahan baku'),
            ('e2', 'Operasional'),
          ]) {
            raw.execute(
              'INSERT INTO expenses (id, business_date, category, amount) VALUES (?, ?, ?, ?)',
              [id, '2026-11-01', category, 1000],
            );
          }
          raw.execute(
            "INSERT INTO store_settings (id, store_name) VALUES ('default', 'Warung')",
          );
          raw.execute('ALTER TABLE store_settings DROP COLUMN custom_couriers');
          raw.execute('ALTER TABLE store_settings DROP COLUMN color_scheme');
          raw.execute('ALTER TABLE store_settings DROP COLUMN qris_image_path');
          raw.execute('DROP TABLE whatsapp_messages');
          raw.execute('DROP TABLE activity_log');
          raw.execute('PRAGMA user_version = 4');
        },
      ),
    );
    final products = await LocalCatalogRepository(db).watchProducts().first;
    expect(products.single.name, 'Kopi Susu');
    expect(products.single.hpp, isNull);
    final expenses = await LocalExpenseRepository(db)
        .watchByDate(DateTime(2026, 11, 1))
        .first;
    expect(
      {for (final e in expenses) e.category: e.costType},
      {'Bahan baku': CostType.variable, 'Operasional': CostType.fixed},
    );
    final s = await LocalSettingsRepository(db).get();
    expect(s.storeName, 'Warung');
    expect(s.plnTariffSen, 144470);
    expect(s.workDaysPerWeek, 6);
    expect(await LocalCatalogRepository(db).watchConsumables().first, isEmpty);
    await db.close();
  });
}
