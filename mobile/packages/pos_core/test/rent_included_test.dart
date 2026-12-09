import 'package:pos_core/pos_core.dart';
import 'package:test/test.dart';

void main() {
  const gas = ConsumableView(
    id: 'gas',
    name: 'Gas',
    kind: ConsumableKind.yieldBased,
    lastPrice: 22000,
    portionsPerUnit: 100,
    includedInRent: true,
    monthlyQuota: 2,
  );
  // 400 W x 30 menit / 20 porsi = 600 watt-menit per porsi; 1 kWh = 100 porsi.
  const rice = ConsumableView(
    id: 'rice',
    name: 'Rice cooker',
    kind: ConsumableKind.appliance,
    watt: 400,
    cookMinutes: 30,
    portionsPerCook: 20,
    includedInRent: true,
    monthlyQuota: 1,
  );
  const cost = ProductCost(
    productId: 'p',
    consumables: [
      ConsumableLink(consumableId: 'gas'),
      ConsumableLink(consumableId: 'rice'),
    ],
  );

  BepReport report(int qty, List<ConsumableView> consumables) => buildBepReport(
    start: DateTime(2026, 11),
    daysOpen: 26,
    tariffSenPerKwh: defaultPlnTariffSen,
    products: const [
      ProductView(id: 'p', name: 'Nasi', price: 10000, categoryId: 'c', hpp: 0),
    ],
    costs: const {'p': cost},
    consumables: consumables,
    sold: [
      SoldItem(
        productId: 'p',
        productName: 'Nasi',
        date: DateTime(2026, 11, 2),
        price: 10000,
        qty: qty,
        lineTotal: 10000 * qty,
        hpp: 0,
      ),
    ],
    expenses: [
      ExpenseView(
        id: 'e',
        category: 'Operasional',
        amount: 50000,
        source: ExpensePaymentSource.cash,
        createdAt: DateTime(2026, 11, 3),
        isPlnBill: true,
      ),
    ],
  );

  test('termasuk sewa: HPP 0 (bukan belum diatur), PLN utuh biaya tetap', () {
    expect(cost.hpp({'gas': gas, 'rice': rice}, tariffSenPerKwh: 144470), 0);
    final r = report(10, [gas, rice]);
    expect(r.variableElectricity, 0);
    expect(r.fixedElectricityCost, 50000);
    expect(r.missingHpp, isEmpty);
  });

  test('peringatan jatah: tepat di jatah aman, lebih satu porsi lewat', () {
    expect((gas.quotaPortions, rice.quotaPortions), (200, 100));
    List<String> over(int qty) => [
      for (final u in report(qty, [gas, rice]).consumables)
        if (u.overQuota) u.consumable.id,
    ];
    expect(over(100), isEmpty);
    expect(over(101), ['rice']);
    expect(over(201), ['gas', 'rice']);
  });

  test('jatah tidak bisa dihitung: tanpa peringatan', () {
    expect(gas.copyWith(monthlyQuota: null).quotaPortions, isNull);
    expect(gas.copyWith(portionsPerUnit: null).quotaPortions, isNull);
    expect(rice.copyWith(watt: null).quotaPortions, isNull);
    expect(gas.copyWith(includedInRent: false).quotaPortions, isNull);
  });
}
