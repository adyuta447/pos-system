import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';

String rpOrDash(int? v) => v == null ? '—' : formatRupiah(v);
String bpOrDash(int? v) => v == null ? '—' : formatBp(v);
String _date(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

/// Tab detail Laporan BEP, urutan sama dengan [BepDetailTab.values].
enum BepDetailTab {
  ringkasan('Ringkasan'),
  laba('Laba'),
  harian('Harian'),
  arusKas('Arus kas'),
  variabel('Biaya variabel'),
  tetap('Biaya tetap'),
  delivery('Delivery');

  const BepDetailTab(this.label);
  final String label;
}

/// Hari yang sudah lewat (atau hari ini) saja; hari mendatang selalu 0.
List<DailySales> pastDays(BepReport r) {
  final now = DateTime.now();
  return [
    for (final d in r.days)
      if (!d.date.isAfter(now)) d,
  ];
}

DateTime _expenseDay(ExpenseView e) {
  final d = e.businessDate ?? e.createdAt;
  return DateTime(d.year, d.month, d.day);
}

/// Tabel di kiri, ringkasan di kanan. Layar sempit: tabel digeser horizontal, bukan dihimpit.
class _TabLayout extends StatelessWidget {
  const _TabLayout({required this.table, required this.side});
  final DataTableCard table;
  final List<Widget> side;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final sideWidth = box.maxWidth < 1200 ? 260.0 : 300.0;
      final room = box.maxWidth - sideWidth - 16;
      // Kolom lebar-bebas (nama) diberi minimal 180 supaya tidak terpotong habis.
      final need = table.columns.fold(24.0, (s, c) => s + (c.width ?? 180));
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Expanded(
            child: room >= need
                ? table
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(width: need, child: table),
                  ),
          ),
          SizedBox(
            width: sideWidth,
            child: ListView(
              children: [
                for (final (i, w) in side.indexed) ...[if (i > 0) const SizedBox(height: 12), w],
              ],
            ),
          ),
        ],
      );
    },
  );
}

Text _num(String v, {bool strong = false, Color? color}) =>
    Text(v, style: (strong ? PosText.bodyStrong : PosText.bodyMuted).copyWith(color: color));

Color? _sign(int v) => v < 0 ? PosColors.red : null;

class BepPanel extends StatelessWidget {
  const BepPanel({
    super.key,
    required this.title,
    required this.rows,
    required this.total,
    this.footer,
  });
  final String title;
  final List<(String, String)> rows;
  final (String, String) total;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: posOutlined(12),
      child: Column(
        spacing: 6,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: PosText.heading),
          const SizedBox(height: 2),
          for (final (label, value) in rows) SummaryRow(label, value),
          const Divider(height: 12),
          // Total ditumpuk (label di atas, angka di bawah) dan angka mengecil bila perlu:
          // tidak pernah terpotong "..." berapa pun besar angka atau lebar layar.
          Text(total.$1, style: PosText.bodyStrong),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(total.$2, maxLines: 1, style: PosText.heading.copyWith(fontSize: 26)),
          ),
          if (footer case final f?) Text(f, style: PosText.caption.copyWith(height: 1.4)),
        ],
      ),
    );
  }
}

BepPanel labaPanel(BepReport r) => BepPanel(
  title: 'Laba (variable costing)',
  rows: [
    ('Penjualan ber-HPP', rpOrDash(r.salesWithHpp)),
    ('HPP terjual', rpOrDash(-r.variableCost)),
    ('Margin kontribusi', rpOrDash(r.bep.contributionMargin)),
    ('Rasio margin', bpOrDash(r.bep.contributionRatioBp)),
    ('Biaya tetap', rpOrDash(-r.fixedCost)),
  ],
  total: ('Laba', rpOrDash(r.profit)),
  footer: 'Margin keamanan ${bpOrDash(r.bep.marginOfSafetyBp)}',
);

BepPanel arusKasPanel(BepReport r) => BepPanel(
  title: 'Arus kas',
  rows: [('Semua penjualan', rpOrDash(r.totalSales)), ('Semua pengeluaran', rpOrDash(-r.cashOut))],
  total: ('Selisih kas', rpOrDash(r.cashFlow)),
  footer:
      'Belanja bahan baku = kas keluar. Di laba yang dihitung HPP dari yang terjual, '
      'jadi tidak dihitung dua kali.',
);

BepPanel? deliveryPanel(BepReport r) => r.deliveries.isEmpty
    ? null
    : BepPanel(
        title: 'Ongkir Delivery',
        rows: [
          ('Order delivery', '${r.deliveries.length}'),
          ('Rata-rata per order', rpOrDash(r.deliveryFeeAverage)),
          for (final MapEntry(:key, :value) in r.deliveryFeeByCourier.entries)
            (key, rpOrDash(value)),
          if (r.deliveryFeeMissing > 0) ('Ongkir belum diisi', '${r.deliveryFeeMissing} order'),
        ],
        total: ('Total ongkir', rpOrDash(r.deliveryFeeTotal)),
        footer:
            'Dana talangan yang dikembalikan driver: tidak dihitung sebagai biaya, '
            'tidak masuk BEP maupun laba.',
      );

BepPanel biayaTetapPanel(BepReport r) => BepPanel(
  title: 'Rincian biaya tetap',
  rows: [
    ('Pengeluaran biaya tetap', rpOrDash(r.fixedExpenses)),
    ('Tagihan PLN', rpOrDash(r.plnBill)),
    ('Listrik alat (sudah di HPP)', rpOrDash(-r.variableElectricity)),
    ('Listrik tetap', rpOrDash(r.fixedElectricityCost)),
  ],
  total: ('Total biaya tetap', rpOrDash(r.fixedCost)),
  footer: 'Hari buka ${r.daysOpen} hari · tarif Rp${formatSen(r.tariffSenPerKwh)}/kWh',
);

/// Laba per produk: siapa yang paling banyak menutup biaya tetap.
class LabaTab extends StatelessWidget {
  const LabaTab({super.key, required this.report});
  final BepReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final rows = [
      for (final p in r.products)
        if (!p.hppMissing) p,
    ]..sort((a, b) => (b.sales - b.variableCost).compareTo(a.sales - a.variableCost));
    final cm = r.bep.contributionMargin;
    return _TabLayout(
      table: DataTableCard(
        columns: const [
          PosColumn('Produk'),
          PosColumn('Terjual', width: 72, alignEnd: true),
          PosColumn('Penjualan', width: 128, alignEnd: true),
          PosColumn('HPP terjual', width: 128, alignEnd: true),
          PosColumn('Margin', width: 128, alignEnd: true),
          PosColumn('Porsi margin', width: 120, alignEnd: true),
        ],
        rowCount: rows.length,
        empty: const EmptyState(
          title: 'Belum ada penjualan ber-HPP',
          message: 'Atur HPP produk dulu.',
        ),
        rowBuilder: (i) {
          final p = rows[i];
          final m = p.sales - p.variableCost;
          return PosRow(
            cells: [
              Text(p.name, style: PosText.body.copyWith(fontWeight: FontWeight.w500)),
              _num('${p.qtySold}'),
              _num(formatRupiah(p.sales)),
              _num(formatRupiah(p.variableCost)),
              _num(formatRupiah(m), strong: true, color: _sign(m)),
              if (cm <= 0)
                _num('—')
              else
                // Jarak kiri: bar tidak menempel ke angka margin di sebelahnya.
                Padding(
                  padding: const EdgeInsets.only(left: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 4,
                    children: [
                      _num(formatBp(_share(m, cm))),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: (_share(m, cm) / 10000).clamp(0, 1),
                          minHeight: 4,
                          color: context.brand,
                          backgroundColor: PosColors.subtle,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
      side: [labaPanel(r)],
    );
  }
}

int _share(int part, int whole) =>
    calculateBep(fixedCost: 0, sales: whole, variableCost: whole - part).contributionRatioBp ?? 0;

/// Per hari: target BEP harian dan sisa biaya tetap yang belum tertutup margin.
class HarianTab extends StatelessWidget {
  const HarianTab({super.key, required this.report});
  final BepReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final days = pastDays(r);
    final remaining = <int>[];
    var left = r.fixedCost;
    DateTime? paidOff;
    for (final d in days) {
      left -= d.contributionMargin;
      remaining.add(left);
      if (left <= 0) paidOff ??= d.date;
    }
    final target = r.dailyBepRupiah;
    final reached = target == null ? 0 : days.where((d) => d.sales >= target).length;
    final total = days.fold(0, (s, d) => s + d.sales);
    return _TabLayout(
      table: DataTableCard(
        columns: const [
          PosColumn('Tanggal', width: 72),
          PosColumn('Penjualan', alignEnd: true),
          PosColumn('HPP', width: 116, alignEnd: true),
          PosColumn('Margin', width: 116, alignEnd: true),
          PosColumn('% target', width: 84, alignEnd: true),
          PosColumn('Sisa biaya tetap', width: 140, alignEnd: true),
        ],
        rowCount: days.length,
        rowBuilder: (i) {
          final d = days[i];
          final pct = progressBp(d.sales, target);
          final ok = pct != null && pct >= 10000;
          return PosRow(
            cells: [
              Text(_date(d.date), style: PosText.body),
              _num(formatRupiah(d.sales), strong: true),
              _num(formatRupiah(d.variableCost)),
              _num(formatRupiah(d.contributionMargin)),
              _num(
                pct == null ? '—' : '${(pct + 50) ~/ 100}%',
                color: ok ? PosColors.green : PosColors.amber,
              ),
              _num(
                remaining[i] <= 0 ? 'Balik modal' : formatRupiah(remaining[i]),
                color: remaining[i] <= 0 ? PosColors.green : null,
              ),
            ],
          );
        },
      ),
      side: [
        BepPanel(
          title: 'Ringkasan harian',
          rows: [
            ('Target BEP harian', rpOrDash(target)),
            ('Rata-rata penjualan', days.isEmpty ? '—' : formatRupiah(total ~/ days.length)),
            ('Hari capai target', '$reached dari ${days.length} hari'),
          ],
          total: ('Balik modal', paidOff == null ? 'Belum' : '${paidOff.day} ${formatMonth(paidOff)}'),
          footer:
              'Sisa biaya tetap = biaya tetap bulan ini dikurangi margin kontribusi '
              'yang terkumpul sampai hari itu.',
        ),
      ],
    );
  }
}

/// Uang masuk vs keluar per hari, dengan saldo berjalan.
class ArusKasTab extends StatelessWidget {
  const ArusKasTab({super.key, required this.report});
  final BepReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final days = pastDays(r);
    final out = <DateTime, int>{};
    final byCategory = <String, int>{};
    for (final e in r.expenses) {
      out[_expenseDay(e)] = (out[_expenseDay(e)] ?? 0) + e.amount;
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
    }
    final balance = <int>[];
    var running = 0;
    for (final d in days) {
      running += d.sales - (out[d.date] ?? 0);
      balance.add(running);
    }
    final categories = byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return _TabLayout(
      table: DataTableCard(
        columns: const [
          PosColumn('Tanggal', width: 72),
          PosColumn('Masuk', alignEnd: true),
          PosColumn('Keluar', width: 128, alignEnd: true),
          PosColumn('Selisih', width: 128, alignEnd: true),
          PosColumn('Saldo berjalan', width: 140, alignEnd: true),
        ],
        rowCount: days.length,
        rowBuilder: (i) {
          final d = days[i];
          final o = out[d.date] ?? 0;
          return PosRow(
            cells: [
              Text(_date(d.date), style: PosText.body),
              _num(formatRupiah(d.sales)),
              _num(formatRupiah(o)),
              _num(formatRupiah(d.sales - o), color: _sign(d.sales - o)),
              _num(formatRupiah(balance[i]), strong: true, color: _sign(balance[i])),
            ],
          );
        },
      ),
      side: [
        arusKasPanel(r),
        BepPanel(
          title: 'Kas keluar per kategori',
          rows: [for (final e in categories) (e.key, formatRupiah(e.value))],
          total: ('Total', formatRupiah(r.cashOut)),
        ),
      ],
    );
  }
}

/// Estimasi vs aktual biaya per porsi tiap bahan dan alat.
class BiayaVariabelTab extends StatelessWidget {
  const BiayaVariabelTab({super.key, required this.report});
  final BepReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final rows = r.consumables;
    final bought = rows.fold(0, (s, u) => s + u.totalPurchased);
    return _TabLayout(
      table: DataTableCard(
        columns: const [
          PosColumn('Bahan / alat'),
          PosColumn('Estimasi/porsi', width: 120, alignEnd: true),
          PosColumn('Dibeli', width: 128, alignEnd: true),
          PosColumn('Porsi terjual', width: 100, alignEnd: true),
          PosColumn('Aktual/porsi', width: 116, alignEnd: true),
          PosColumn('Selisih', width: 96, alignEnd: true),
        ],
        rowCount: rows.length,
        empty: const EmptyState(title: 'Belum ada bahan', message: 'Tambah di Bahan baku & alat.'),
        rowBuilder: (i) {
          final u = rows[i];
          final est = u.estimatedCostPerPortion;
          final act = u.actualCostPerPortion;
          final diff = est == null || act == null ? null : act - est;
          return PosRow(
            cells: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    u.consumable.name,
                    style: PosText.body.copyWith(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    u.unitsPurchased == 0
                        ? u.consumable.kind.label
                        : '${u.consumable.kind.label} · ${u.unitsPurchased}× beli',
                    style: PosText.caption,
                  ),
                ],
              ),
              _num(rpOrDash(est)),
              _num(formatRupiah(u.totalPurchased)),
              _num('${u.weightedPortionsSold}'),
              _num(rpOrDash(act), strong: true),
              _num(
                diff == null ? '—' : '${diff > 0 ? '+' : ''}${formatRupiah(diff)}',
                color: diff != null && diff > 0 ? PosColors.red : null,
              ),
            ],
          );
        },
      ),
      side: [
        BepPanel(
          title: 'Belanja vs HPP',
          rows: [
            ('Belanja bahan tertaut', formatRupiah(bought)),
            ('HPP terjual', formatRupiah(r.variableCost)),
          ],
          total: ('Selisih', formatRupiah(bought - r.variableCost)),
          footer:
              'Selisih plus = stok sisa atau bahan lebih boros dari resep. Aktual/porsi jauh di '
              'atas estimasi: perbarui isi kemasan atau porsi per unit di Bahan & alat.',
        ),
      ],
    );
  }
}

/// Pengeluaran biaya tetap dikelompokkan per item.
class BiayaTetapTab extends StatelessWidget {
  const BiayaTetapTab({super.key, required this.report});
  final BepReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final groups = <String, ({String category, int count, int total, bool pln})>{};
    for (final e in r.expenses) {
      if (e.costType != CostType.fixed) continue;
      final key = (e.item ?? '').trim().isEmpty ? e.category : e.item!.trim();
      final g = groups[key];
      groups[key] = (
        category: e.category,
        count: (g?.count ?? 0) + 1,
        total: (g?.total ?? 0) + e.amount,
        pln: (g?.pln ?? false) || e.isPlnBill,
      );
    }
    final rows = groups.entries.toList()..sort((a, b) => b.value.total.compareTo(a.value.total));
    return _TabLayout(
      table: DataTableCard(
        columns: const [
          PosColumn('Item'),
          PosColumn('Kategori', width: 128),
          PosColumn('Dicatat', width: 72, alignEnd: true),
          PosColumn('Total', width: 140, alignEnd: true),
        ],
        rowCount: rows.length,
        empty: const EmptyState(
          title: 'Belum ada biaya tetap',
          message:
              'Catat sewa, gaji, internet, atau listrik di Pengeluaran dengan jenis Biaya Tetap.',
        ),
        rowBuilder: (i) {
          final MapEntry(key: name, value: g) = rows[i];
          return PosRow(
            cells: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: PosText.body.copyWith(fontWeight: FontWeight.w500)),
                  if (g.pln) Text('Tagihan PLN: dipotong listrik alat', style: PosText.caption),
                ],
              ),
              Text(g.category, style: PosText.bodyMuted),
              _num('${g.count}×'),
              _num(formatRupiah(g.total), strong: true),
            ],
          );
        },
      ),
      side: [biayaTetapPanel(r)],
    );
  }
}

class DeliveryTab extends StatelessWidget {
  const DeliveryTab({super.key, required this.report});
  final BepReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final rows = r.deliveries;
    return _TabLayout(
      table: DataTableCard(
        columns: const [
          PosColumn('No. struk'),
          PosColumn('Tanggal', width: 72),
          PosColumn('Kurir', width: 120),
          PosColumn('Makanan', width: 120, alignEnd: true),
          PosColumn('Ongkir', width: 120, alignEnd: true),
        ],
        rowCount: rows.length,
        empty: const EmptyState(title: 'Belum ada order delivery', message: 'Bulan ini kosong.'),
        rowBuilder: (i) {
          final d = rows[i];
          return PosRow(
            cells: [
              Text(d.receiptNo, style: PosText.body),
              Text(_date(d.date), style: PosText.bodyMuted),
              Text(d.courier ?? '—', style: PosText.bodyMuted),
              _num(formatRupiah(d.foodTotal)),
              _num(
                d.fee == null ? 'Belum diisi' : formatRupiah(d.fee!),
                color: d.fee == null ? PosColors.amber : null,
              ),
            ],
          );
        },
      ),
      side: [?deliveryPanel(r)],
    );
  }
}
