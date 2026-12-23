import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_data/src/repositories.dart' show retireAppliances;

void main() {
  test('v18: listrik alat keluar dari modal, barisnya tetap tersimpan', () async {
    final db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final catalog = LocalCatalogRepository(db);
    final product = await catalog.saveProduct(
      ProductView(
        id: '',
        name: 'Nasi',
        price: 20000,
        categoryId: await catalog.saveCategory(name: 'Makanan'),
      ),
      isNew: true,
    );
    final rice = await catalog.saveConsumable(
      const ConsumableView(
        id: '',
        name: 'Rice cooker',
        kind: ConsumableKind.appliance,
        watt: 400,
        cookMinutes: 30,
        portionsPerCook: 20,
      ),
    );
    await catalog.saveProductCost(
      ProductCost(
        productId: product,
        direct: const [DirectCost(name: 'Ayam', costPerPortion: 7000)],
        consumables: [ConsumableLink(consumableId: rice)],
      ),
    );
    Future<int?> hpp() async =>
        (await catalog.watchProducts().first).single.hpp;
    expect(await hpp(), greaterThan(7000));

    await retireAppliances(db);

    expect(await hpp(), 7000);
    expect(await catalog.watchConsumables().first, isEmpty);
    expect(await db.select(db.consumables).get(), hasLength(1));
  });
}
