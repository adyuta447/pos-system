// Smoke test mobile-dev untuk ekspor Excel: struktur file, rumus asli, dan nilai cache golden.
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_kasir/features/laporan/bep_export.dart';

/// Bulan golden "Nasi Ayam Goreng": 1.200 porsi, biaya tetap 7.400.000 (termasuk sisa PLN
/// 350.000), plus satu produk tanpa HPP dan belanja bahan baku sebagai kas keluar.
BepReport goldenReport() {
  const minyak = ConsumableView(
    id: 'minyak',
    name: 'Minyak',
    kind: ConsumableKind.yieldBased,
    unitLabel: 'jerigen',
    lastPrice: 36000,
    portionsPerUnit: 150,
  );
  const gas = ConsumableView(
    id: 'gas',
    name: 'Gas',
    kind: ConsumableKind.yieldBased,
    unitLabel: 'tabung',
    lastPrice: 22000,
    portionsPerUnit: 200,
  );
  const rice = ConsumableView(
    id: 'rice',
    name: 'Rice cooker',
    kind: ConsumableKind.appliance,
    watt: 400,
    cookMinutes: 30,
    warmWatt: 40,
    warmMinutes: 240,
    portionsPerCook: 20,
  );
  final month = DateTime(2026, 11);
  var n = 0;
  ExpenseView exp(
    int amount, {
    CostType type = CostType.fixed,
    bool pln = false,
    String? link,
    int qty = 1,
  }) => ExpenseView(
    id: 'e${n++}',
    category: type == CostType.fixed ? 'Operasional' : 'Bahan baku',
    amount: amount,
    source: ExpensePaymentSource.cash,
    createdAt: month,
    businessDate: month,
    costType: type,
    isPlnBill: pln,
    consumableId: link,
    qty: qty,
  );
  return buildBepReport(
    start: month,
    daysOpen: 26,
    tariffSenPerKwh: 144470,
    products: const [
      ProductView(
        id: 'nasi',
        name: 'Nasi Ayam Goreng',
        price: 20000,
        categoryId: 'c',
        hpp: 11056,
      ),
      ProductView(id: 'teh', name: 'Es Teh', price: 5000, categoryId: 'c'),
    ],
    costs: const {
      'nasi': ProductCost(
        productId: 'nasi',
        direct: [DirectCost(name: 'Ayam', costPerPortion: 9680)],
        consumables: [
          ConsumableLink(consumableId: 'minyak'),
          ConsumableLink(consumableId: 'gas'),
          ConsumableLink(consumableId: 'rice'),
        ],
      ),
    },
    consumables: const [gas, minyak, rice],
    sold: [
      for (var d = 1; d <= 30; d++)
        SoldItem(
          productId: 'nasi',
          productName: 'Nasi Ayam Goreng',
          date: DateTime(2026, 11, d),
          price: 20000,
          qty: 40,
          lineTotal: 800000,
          hpp: 11056,
        ),
      SoldItem(
        productId: 'teh',
        productName: 'Es Teh',
        date: DateTime(2026, 11, 2),
        price: 5000,
        qty: 5,
        lineTotal: 25000,
      ),
    ],
    expenses: [
      exp(2500000),
      exp(4000000),
      exp(250000),
      exp(300000),
      // Listrik alat terpakai 26 × 1.200 = 31.200; sisa PLN 350.000 jadi biaya tetap.
      exp(381200, pln: true),
      exp(999000, type: CostType.variable),
      exp(220000, type: CostType.variable, link: 'gas', qty: 10),
    ],
    // Golden delivery: ongkir hanya dicatat, angka BEP tidak berubah.
    deliveries: [
      DeliveryOrder(
        receiptNo: 'INV-1',
        date: month,
        foodTotal: 60000,
        courier: 'Gojek',
        fee: 12000,
      ),
      DeliveryOrder(
        receiptNo: 'INV-2',
        date: month,
        foodTotal: 20000,
        courier: 'Grab',
        fee: 9000,
      ),
      DeliveryOrder(
        receiptNo: 'INV-3',
        date: month,
        foodTotal: 20000,
        courier: 'Gojek',
      ),
    ],
  );
}

Map<String, String> _unzip(List<int> bytes) => {
  for (final f in ZipDecoder().decodeBytes(bytes))
    if (f.isFile) f.name: utf8.decode(f.content),
};

void main() {
  test('laporan golden: angka sama dengan spec', () {
    final r = goldenReport();
    expect(r.fixedCost, 7400000);
    expect(r.fixedElectricityCost, 350000);
    expect(r.bep.contributionMargin, 10732800);
    expect(r.bep.contributionRatioBp, 4472);
    expect(r.bep.bepRupiah, 16547406);
    expect(r.profit, 3332800);
    expect(r.bep.marginOfSafetyBp, 3105);
    final nasi = r.products.firstWhere((p) => p.productId == 'nasi');
    expect((nasi.bepUnits, nasi.bepUnitsPerDay), (828, 32));
    expect(r.missingHpp.single.name, 'Es Teh');
    expect(r.totalSales, 24025000);
    expect(r.cashFlow, 24025000 - r.cashOut);
    final gas = r.consumables.firstWhere((c) => c.consumable.id == 'gas');
    expect(gas.estimatedCostPerPortion, 110);
    expect(gas.weightedPortionsSold, 1200);
    expect(gas.actualCostPerPortion, 183); // 220.000 / 1.200
    expect(gas.suggestedPortionsPerUnit, 120);
    expect(r.deliveryFeeTotal, 21000);
    expect(r.deliveryFeeAverage, 10500);
    expect(r.deliveryFeeByCourier, {'Gojek': 12000, 'Grab': 9000});
    expect(r.deliveryFeeMissing, 1);
  });

  test('xlsx: enam sheet, rumus asli, nilai cache golden', () {
    final bytes = buildBepXlsx(goldenReport(), storeName: 'Warung Uji');
    final out = Platform.environment['BEP_XLSX_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);

    final files = _unzip(bytes);
    final workbook = files['xl/workbook.xml']!;
    for (final name in [
      'Ringkasan',
      'Per Produk',
      'Pengeluaran',
      'BEP Harian',
      'Biaya Variabel',
      'Cara Hitung',
      'Delivery',
    ]) {
      expect(workbook, contains('name="$name"'));
    }
    expect(workbook, contains('fullCalcOnLoad="1"'));

    final ringkasan = files['xl/worksheets/sheet1.xml']!;
    expect(
      ringkasan,
      contains(
        '<f>IF(B12&lt;=0,&quot;&quot;,ROUND(B17*B10/B12,0))</f><v>16547406</v>',
      ),
    );
    expect(
      ringkasan,
      contains('<f>IF(B12&lt;=0,&quot;&quot;,(B12-B17)/B12)</f><v>0.3105</v>'),
    );
    expect(ringkasan, contains('<v>7400000</v>'));
    final produk = files['xl/worksheets/sheet2.xml']!;
    expect(
      produk,
      contains("ROUNDUP('Ringkasan'!\$B\$17/D2,0))</f><v>828</v>"),
    );
    expect(produk, contains('HPP belum diatur'));
    expect(bepFileName(DateTime(2026, 11)), 'Laporan-BEP-2026-11.xlsx');
  });
}
