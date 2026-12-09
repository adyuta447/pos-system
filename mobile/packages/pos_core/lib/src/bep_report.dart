// Laporan BEP satu bulan: menggabungkan penjualan, HPP snapshot, pengeluaran, dan bahan habis
// pakai menjadi angka yang sama untuk kartu kasir, halaman Laporan BEP, dan ekspor Excel.

import 'bep.dart';
import 'dates.dart';
import 'models.dart';

/// Satu baris item terjual (transaksi tidak void) dengan snapshot harga dan HPP.
class SoldItem {
  const SoldItem({
    required this.productId,
    required this.productName,
    required this.date,
    required this.price,
    required this.qty,
    required this.lineTotal,
    this.hpp,
  });

  final String productId;
  final String productName;

  /// Tanggal bisnis (tanpa jam).
  final DateTime date;
  final int price;
  final int qty;
  final int lineTotal;
  final int? hpp;
}

class ProductBepRow {
  const ProductBepRow({
    required this.productId,
    required this.name,
    required this.price,
    required this.hpp,
    required this.qtySold,
    required this.sales,
    required this.variableCost,
    required this.qtyWithoutHpp,
    required this.salesWithoutHpp,
    required this.bepUnits,
    required this.bepUnitsPerDay,
  });

  final String productId;
  final String name;

  /// Harga jual dan HPP saat ini (untuk BEP unit). HPP null = belum diatur.
  final int price;
  final int? hpp;

  /// Hanya item yang punya snapshot HPP; ini yang masuk total BEP.
  final int qtySold;
  final int sales;
  final int variableCost;

  /// Item yang terjual saat HPP belum diatur: tidak masuk total BEP.
  final int qtyWithoutHpp;
  final int salesWithoutHpp;

  /// ceil(biaya tetap / (harga - HPP)); null bila HPP belum diatur atau harga <= HPP.
  final int? bepUnits;
  final int? bepUnitsPerDay;

  bool get hppMissing => hpp == null;
  int? get marginPerUnit => switch (hpp) {
    final h? => price - h,
    null => null,
  };
}

/// Satu pesanan delivery (tidak void). [foodTotal] tanpa ongkir.
class DeliveryOrder {
  const DeliveryOrder({
    required this.receiptNo,
    required this.date,
    required this.foodTotal,
    this.courier,
    this.fee,
  });
  final String receiptNo;
  final DateTime date;
  final int foodTotal;
  final String? courier;

  /// Null = "Ongkir belum diisi".
  final int? fee;
}

class DailySales {
  const DailySales({
    required this.date,
    required this.sales,
    required this.salesWithHpp,
    this.variableCost = 0,
  });
  final DateTime date;
  final int sales;
  final int salesWithHpp;

  /// HPP snapshot dari item ber-HPP yang terjual hari itu.
  final int variableCost;

  int get contributionMargin => salesWithHpp - variableCost;
}

/// Estimasi vs aktual satu bahan habis pakai dalam periode.
class ConsumableUsage {
  const ConsumableUsage({
    required this.consumable,
    required this.estimatedCostPerPortion,
    required this.totalPurchased,
    required this.unitsPurchased,
    required this.weightedPortionsSold,
    required this.actualCostPerPortion,
    required this.suggestedPortionsPerUnit,
  });

  final ConsumableView consumable;
  final int? estimatedCostPerPortion;
  final int totalPurchased;
  final int unitsPurchased;
  final int weightedPortionsSold;
  final int? actualCostPerPortion;
  final int? suggestedPortionsPerUnit;

  /// Porsi terjual melebihi jatah yang termasuk sewa.
  bool get overQuota => switch (consumable.quotaPortions) {
    final q? => weightedPortionsSold > q,
    null => false,
  };
}

class BepReport {
  const BepReport({
    required this.start,
    required this.end,
    required this.daysOpen,
    required this.tariffSenPerKwh,
    required this.products,
    required this.expenses,
    required this.days,
    required this.consumables,
    required this.totalSales,
    required this.salesWithHpp,
    required this.variableCost,
    required this.fixedExpenses,
    required this.plnBill,
    required this.variableElectricity,
    required this.fixedElectricityCost,
    required this.cashOut,
    required this.bep,
    required this.dailyBepRupiah,
    this.deliveries = const [],
  });

  /// Hari pertama dan terakhir (inklusif) periode laporan; biasanya satu bulan, atau rentang
  /// bebas satu bulan sejak tanggal tertentu ([periodEndFrom]).
  final DateTime start;
  final DateTime end;
  final int daysOpen;
  final int tariffSenPerKwh;
  final List<ProductBepRow> products;
  final List<ExpenseView> expenses;
  final List<DailySales> days;
  final List<ConsumableUsage> consumables;

  /// Semua penjualan (termasuk produk tanpa HPP): jumlah total baris item, tanpa pajak tambahan.
  final int totalSales;

  /// Penjualan yang masuk hitungan BEP (punya snapshot HPP).
  final int salesWithHpp;

  /// HPP dari yang terjual (variable costing).
  final int variableCost;

  /// Pesanan delivery bulan ini. Ongkir ditagih ke pelanggan (ikut total struk) tapi tidak masuk BEP, HPP, maupun laba.
  final List<DeliveryOrder> deliveries;

  /// Pengeluaran Biaya Tetap selain tagihan PLN.
  final int fixedExpenses;
  final int plnBill;

  /// Listrik alat yang sudah masuk HPP dari porsi terjual.
  final int variableElectricity;

  /// Sisa tagihan PLN yang jadi biaya tetap (kulkas, lampu).
  final int fixedElectricityCost;

  /// Semua pengeluaran tercatat (arus kas keluar).
  final int cashOut;
  final BepResult bep;

  /// Pengeluaran per tanggal laporan (tanpa jam), untuk arus kas harian.
  Map<DateTime, int> get cashOutByDay {
    final out = <DateTime, int>{};
    for (final e in expenses) {
      final k = dateOnly(e.businessDate ?? e.createdAt);
      out[k] = (out[k] ?? 0) + e.amount;
    }
    return out;
  }

  /// ceil(BEP rupiah / hari buka). Null bila BEP tidak bisa dihitung.
  final int? dailyBepRupiah;

  int get fixedCost => fixedExpenses + fixedElectricityCost;

  /// Arus kas: semua uang masuk dikurangi semua uang keluar (termasuk belanja bahan).
  int get cashFlow => totalSales - cashOut;

  /// Laba (variable costing) hanya dari produk ber-HPP: penjualan - HPP terjual - biaya tetap.
  int get profit => bep.profit;

  int get salesWithoutHpp => totalSales - salesWithHpp;

  /// Produk aktif yang HPP-nya belum diatur, atau yang pernah terjual tanpa HPP.
  List<ProductBepRow> get missingHpp => [
    for (final p in products)
      if (p.hppMissing || p.qtyWithoutHpp > 0) p,
  ];

  Iterable<int> get _fees => deliveries.map((d) => d.fee).nonNulls;
  int get deliveryFeeTotal => _fees.fold(0, (s, f) => s + f);
  int get deliveryFeeMissing => deliveries.where((d) => d.fee == null).length;

  /// Rata-rata dari pesanan yang ongkirnya sudah diisi (half up). Null bila belum ada.
  int? get deliveryFeeAverage {
    final n = _fees.length;
    return n == 0 ? null : (deliveryFeeTotal * 2 + n) ~/ (n * 2);
  }

  /// Total ongkir per kurir; kurir kosong = "Lainnya".
  Map<String, int> get deliveryFeeByCourier {
    final m = <String, int>{};
    for (final d in deliveries) {
      if (d.fee case final f?) {
        m.update(d.courier ?? 'Lainnya', (v) => v + f, ifAbsent: () => f);
      }
    }
    return m;
  }

  DailySales? dayOf(DateTime d) {
    final i = _dayIndex(start, d);
    return i >= 0 && i < days.length ? days[i] : null;
  }
}

/// Selisih hari kalender (tanpa terpengaruh pergantian jam musim).
int _dayIndex(DateTime start, DateTime d) => DateTime.utc(
  d.year,
  d.month,
  d.day,
).difference(DateTime.utc(start.year, start.month, start.day)).inDays;

/// Akhir periode satu bulan yang mulai di [start]: sehari sebelum tanggal yang sama di bulan
/// berikutnya (17 Sep → 16 Okt), jadi periode berurutan tidak tumpang tindih. Tanggal 1 = bulan
/// kalender penuh. Bila bulan berikutnya lebih pendek, dipakai hari terakhirnya.
DateTime periodEndFrom(DateTime start) {
  final nextMonthLength = DateTime(start.year, start.month + 2, 0).day;
  final day = start.day > nextMonthLength ? nextMonthLength : start.day;
  return DateTime(start.year, start.month + 1, day - 1);
}

/// Awal periode satu bulan yang berakhir sehari sebelum [picked] (1 Des → 1 Nov, 17 Okt → 17 Sep),
/// kebalikan [periodEndFrom]. Bila bulan sebelumnya lebih pendek, dipakai hari terakhirnya.
DateTime periodStartBefore(DateTime picked) {
  final prevLength = DateTime(picked.year, picked.month, 0).day;
  return DateTime(
    picked.year,
    picked.month - 1,
    picked.day > prevLength ? prevLength : picked.day,
  );
}

/// Persentase pencapaian dalam bp (half up). Null bila target tidak ada.
int? progressBp(int value, int? target) {
  if (target == null || target <= 0 || value < 0) return null;
  return (value * 20000 + target) ~/ (target * 2);
}

/// Susun laporan periode [start]..[end] (inklusif; bawaan: satu bulan penuh) dari data mentah. [sold] hanya item dari transaksi tidak void,
/// [expenses] hanya pengeluaran yang tidak dihapus; keduanya sudah difilter ke periode itu.
BepReport buildBepReport({
  required DateTime start,
  DateTime? end,
  required int daysOpen,
  required int tariffSenPerKwh,
  required List<ProductView> products,
  required Map<String, ProductCost> costs,
  required List<ConsumableView> consumables,
  required List<SoldItem> sold,
  required List<ExpenseView> expenses,
  List<DeliveryOrder> deliveries = const [],
}) {
  final from = dateOnly(start);
  final to = end == null ? endOfMonth(from) : dateOnly(end);
  final byConsumable = {for (final c in consumables) c.id: c};

  // Listrik alat yang sudah dibebankan lewat HPP: hanya item ber-HPP. Item tanpa HPP tidak
  // menanggung biaya variabel, jadi listriknya tetap tercakup di biaya tetap.
  var variableElectricity = 0;
  final weighted = <String, int>{};
  for (final s in sold) {
    final links = costs[s.productId]?.consumables ?? const <ConsumableLink>[];
    for (final l in links) {
      final c = byConsumable[l.consumableId];
      if (c == null) continue;
      weighted[c.id] = (weighted[c.id] ?? 0) + s.qty * l.weight;
      if (s.hpp != null && c.kind == ConsumableKind.appliance) {
        final perPortion = c.costPerPortion(
          weight: l.weight,
          tariffSenPerKwh: tariffSenPerKwh,
        );
        variableElectricity += (perPortion ?? 0) * s.qty;
      }
    }
  }

  var plnBill = 0;
  var fixedExpenses = 0;
  var cashOut = 0;
  final purchased = <String, int>{};
  final units = <String, int>{};
  for (final e in expenses) {
    cashOut += e.amount;
    if (e.isPlnBill) {
      plnBill += e.amount;
    } else if (e.costType == CostType.fixed) {
      fixedExpenses += e.amount;
    }
    if (e.consumableId case final id?) {
      purchased[id] = (purchased[id] ?? 0) + e.amount;
      units[id] = (units[id] ?? 0) + e.qty;
    }
  }
  final fixedElec = fixedElectricity(
    monthlyBill: plnBill,
    variableElectricityUsed: variableElectricity,
  );
  final fixedCost = fixedExpenses + fixedElec;

  var totalSales = 0;
  var salesWithHpp = 0;
  var variableCost = 0;
  final dayCount = _dayIndex(from, to) + 1;
  final daySales = List.filled(dayCount, 0);
  final daySalesHpp = List.filled(dayCount, 0);
  final dayVc = List.filled(dayCount, 0);
  final agg = <String, _Agg>{};
  for (final s in sold) {
    totalSales += s.lineTotal;
    final di = _dayIndex(from, s.date);
    final inPeriod = di >= 0 && di < dayCount;
    if (inPeriod) daySales[di] += s.lineTotal;
    final a = agg.putIfAbsent(s.productId, () => _Agg(s.productName, s.price));
    final hpp = s.hpp;
    if (hpp == null) {
      a.qtyNo += s.qty;
      a.salesNo += s.lineTotal;
      continue;
    }
    a.qty += s.qty;
    a.sales += s.lineTotal;
    a.vc += hpp * s.qty;
    salesWithHpp += s.lineTotal;
    variableCost += hpp * s.qty;
    if (inPeriod) {
      daySalesHpp[di] += s.lineTotal;
      dayVc[di] += hpp * s.qty;
    }
  }

  ProductBepRow row(String id, String name, int price, int? hpp) {
    final a = agg[id];
    final unitsBep = hpp == null
        ? null
        : bepUnits(
            fixedCost: fixedCost,
            price: price,
            variableCostPerUnit: hpp,
          );
    return ProductBepRow(
      productId: id,
      name: name,
      price: price,
      hpp: hpp,
      qtySold: a?.qty ?? 0,
      sales: a?.sales ?? 0,
      variableCost: a?.vc ?? 0,
      qtyWithoutHpp: a?.qtyNo ?? 0,
      salesWithoutHpp: a?.salesNo ?? 0,
      bepUnits: unitsBep,
      bepUnitsPerDay: unitsBep == null || daysOpen <= 0
          ? null
          : perDay(unitsBep, daysOpen),
    );
  }

  final known = {for (final p in products) p.id};
  final rows = [
    for (final p in products)
      if (p.active || agg.containsKey(p.id)) row(p.id, p.name, p.price, p.hpp),
    // Produk yang sudah dihapus tetapi terjual bulan ini: pakai snapshot nama dan harga.
    for (final MapEntry(:key, :value) in agg.entries)
      if (!known.contains(key)) row(key, value.name, value.price, null),
  ];

  final bep = calculateBep(
    fixedCost: fixedCost,
    sales: salesWithHpp,
    variableCost: variableCost,
  );
  final bepRupiah = bep.bepRupiah;
  final dailyBep = bepRupiah == null || daysOpen <= 0
      ? null
      : perDay(bepRupiah, daysOpen);

  return BepReport(
    start: from,
    end: to,
    daysOpen: daysOpen,
    tariffSenPerKwh: tariffSenPerKwh,
    products: rows,
    expenses: expenses,
    days: [
      for (var i = 0; i < dayCount; i++)
        DailySales(
          date: DateTime(from.year, from.month, from.day + i),
          sales: daySales[i],
          salesWithHpp: daySalesHpp[i],
          variableCost: dayVc[i],
        ),
    ],
    consumables: [
      for (final c in consumables)
        _usage(c, purchased, units, weighted, tariffSenPerKwh),
    ],
    totalSales: totalSales,
    salesWithHpp: salesWithHpp,
    variableCost: variableCost,
    fixedExpenses: fixedExpenses,
    plnBill: plnBill,
    variableElectricity: variableElectricity,
    fixedElectricityCost: fixedElec,
    cashOut: cashOut,
    bep: bep,
    dailyBepRupiah: dailyBep,
    deliveries: deliveries,
  );
}

ConsumableUsage _usage(
  ConsumableView c,
  Map<String, int> purchased,
  Map<String, int> units,
  Map<String, int> weighted,
  int tariffSenPerKwh,
) {
  // Bahan baku: "porsi" = satuan takaran (g/ml/pcs); takaran tersimpan × 1000, half up.
  final scale = c.kind == ConsumableKind.ingredient ? ingredientAmountScale : 1;
  final used = ((weighted[c.id] ?? 0) * 2 + scale) ~/ (scale * 2);
  return ConsumableUsage(
    consumable: c,
    estimatedCostPerPortion: c.costPerPortion(
      weight: scale,
      tariffSenPerKwh: tariffSenPerKwh,
    ),
    totalPurchased: purchased[c.id] ?? 0,
    unitsPurchased: units[c.id] ?? 0,
    weightedPortionsSold: used,
    actualCostPerPortion: actualCostPerPortion(
      totalPurchased: purchased[c.id] ?? 0,
      weightedPortionsSold: used,
    ),
    suggestedPortionsPerUnit: suggestedPortionsPerUnit(
      unitsPurchased: units[c.id] ?? 0,
      weightedPortionsSold: used,
    ),
  );
}

class _Agg {
  _Agg(this.name, this.price);
  final String name;
  final int price;
  var qty = 0;
  var sales = 0;
  var vc = 0;
  var qtyNo = 0;
  var salesNo = 0;
}
