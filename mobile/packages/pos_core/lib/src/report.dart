import 'dates.dart';
import 'models.dart';

/// Satu batang grafik: awal jam (laporan 1 hari) atau awal hari (rentang).
typedef ReportBar = ({DateTime start, int amount});
typedef ProductSales = ({String name, int qty, int amount});

/// Ringkasan penjualan satu periode. Transaksi void tidak dihitung (PRD), hanya dijumlah.
class SalesReport {
  const SalesReport({
    required this.sales,
    required this.count,
    required this.voidCount,
    required this.tax,
    required this.byMethod,
    required this.byOrderType,
    required this.hourly,
    required this.bars,
    required this.topProducts,
  });

  final int sales;
  final int count;
  final int voidCount;
  final int tax;
  final Map<PaymentMethod, int> byMethod;
  final Map<String, int> byOrderType;

  /// true: [bars] per jam (periode 1 hari), false: per hari.
  final bool hourly;
  final List<ReportBar> bars;

  /// Urut dari qty terbanyak.
  final List<ProductSales> topProducts;

  int get average => count == 0 ? 0 : (sales / count).round();

  factory SalesReport.build(
    List<TransactionView> transactions, {
    required DateTime from,
    required DateTime to,

    /// null = semua produk.
    int? top = 10,
  }) {
    final valid = transactions.where((t) => !t.isVoid).toList();
    int sum(Iterable<TransactionView> ts) => ts.fold(0, (s, t) => s + t.total);

    final products = <String, ProductSales>{};
    for (final t in valid) {
      final net = t.netLineTotals;
      for (final (n, i) in t.items.indexed) {
        final p = products[i.productId];
        products[i.productId] = (
          name: i.name,
          qty: (p?.qty ?? 0) + i.qty,
          amount: (p?.amount ?? 0) + net[n],
        );
      }
    }

    final hourly = dateOnly(from) == dateOnly(to);
    final List<ReportBar> bars;
    if (hourly) {
      // Hanya jam buka: dari transaksi pertama sampai terakhir.
      final hours = valid.map((t) => t.createdAt.hour);
      bars = valid.isEmpty
          ? const []
          : [
              for (
                var h = hours.reduce((a, b) => a < b ? a : b);
                h <= hours.reduce((a, b) => a > b ? a : b);
                h++
              )
                (
                  start: dateOnly(from).add(Duration(hours: h)),
                  amount: sum(valid.where((t) => t.createdAt.hour == h)),
                ),
            ];
    } else {
      bars = [
        for (
          var d = dateOnly(from);
          !d.isAfter(dateOnly(to));
          d = DateTime(d.year, d.month, d.day + 1)
        )
          (
            start: d,
            amount: sum(valid.where((t) => dateOnly(t.createdAt) == d)),
          ),
      ];
    }

    return SalesReport(
      sales: sum(valid),
      count: valid.length,
      voidCount: transactions.length - valid.length,
      tax: valid.fold(0, (s, t) => s + t.taxAmount),
      byMethod: {
        for (final m in PaymentMethod.values)
          m: sum(valid.where((t) => t.method == m)),
      },
      byOrderType: {
        for (final o in orderTypes)
          o: sum(valid.where((t) => t.orderType == o)),
      },
      hourly: hourly,
      bars: bars,
      topProducts:
          (products.values.toList()..sort((a, b) => b.qty.compareTo(a.qty)))
              .take(top ?? products.length)
              .toList(),
    );
  }
}
