import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';

void main() {
  test(
    'centang sewa menghitung ulang HPP; pembelian jadi biaya tetap',
    () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final catalog = LocalCatalogRepository(db);
      final expenses = LocalExpenseRepository(db);
      final product = await catalog.saveProduct(
        ProductView(
          id: '',
          name: 'Gorengan',
          price: 2000,
          categoryId: await catalog.saveCategory(name: 'Makanan'),
        ),
        isNew: true,
      );
      const gas = ConsumableView(
        id: '',
        name: 'Gas',
        kind: ConsumableKind.yieldBased,
        lastPrice: 22000,
        portionsPerUnit: 100,
      );
      final id = await catalog.saveConsumable(gas);
      await catalog.saveProductCost(
        ProductCost(
          productId: product,
          consumables: [ConsumableLink(consumableId: id)],
        ),
      );
      Future<int?> hpp() async =>
          (await catalog.watchProducts().first).single.hpp;
      expect(await hpp(), 220);

      await catalog.saveConsumable(
        gas.copyWith(id: id, includedInRent: true, monthlyQuota: 3),
      );
      expect(await hpp(), 0);
      final saved = (await catalog.watchConsumables().first).single;
      expect((saved.includedInRent, saved.monthlyQuota), (true, 3));

      await expenses.save(
        category: 'Bahan baku',
        amount: 23000,
        source: ExpensePaymentSource.cash,
        date: DateTime.now(),
        costType: CostType.variable,
        consumableId: id,
      );
      final e = (await expenses.watchByDate(DateTime.now()).first).single;
      expect((e.costType, e.consumableId), (CostType.fixed, id));
      expect(await hpp(), 0);

      await catalog.saveConsumable(gas.copyWith(id: id, lastPrice: 23000));
      expect(await hpp(), 230);
      expect(
        (await catalog.watchConsumables().first).single.monthlyQuota,
        isNull,
      );
    },
  );
}
