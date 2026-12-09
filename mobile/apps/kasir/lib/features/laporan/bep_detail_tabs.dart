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

/// Isi satu tab BEP: tabel di daftar, [side] kartu ringkasan di panel rincian (bisa ditutup).
typedef BepTabContent = ({DataTableCard table, List<Widget> side});

/// Hari yang sudah lewat (atau hari ini) saja; hari mendatang selalu 0.
List<DailySales> pastDays(BepReport r) {
  final now = DateTime.now();
  return [
    for (final d in r.days)
      if (!d.date.isAfter(now)) d,
  ];
}

/// Selisih berangka: tambah tanda + untuk yang positif (negatif sudah bertanda minus).
String _signed(int v) => v > 0 ? '+${formatRupiah(v)}' : formatRupiah(v);

/// Rincian per kelompok, terbesar dulu; bagian dihitung terhadap [total].
BreakdownCard _breakdown(
  String title,
  Map<String, int> parts,
  int total, {
  String? empty,
}) {
  final sorted = parts.entries.where((e) => e.value > 0).toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return BreakdownCard(
    title: title,
    total: formatRupiah(total),
    empty: empty ?? 'Belum ada data.',
    items: [
      for (final e in sorted)
        (e.key, formatRupiah(e.value), total <= 0 ? 0.0 : e.value / total),
    ],
  );
}

SummaryCard labaPanel(BepReport r) => SummaryCard(
  title: 'Hitungan laba',
  rows: [
    ('Penjualan ber-HPP', rpOrDash(r.salesWithHpp)),
    ('HPP terjual', rpOrDash(-r.variableCost)),
    ('Margin kontribusi', rpOrDash(r.bep.contributionMargin)),
    ('Rasio margin', bpOrDash(r.bep.contributionRatioBp)),
    ('Biaya tetap', rpOrDash(-r.fixedCost)),
  ],
  totalLabel: 'Laba',
  totalValue: rpOrDash(r.profit),
  footer: 'Margin keamanan ${bpOrDash(r.bep.marginOfSafetyBp)}',
);

SummaryCard arusKasPanel(BepReport r) => SummaryCard(
  title: 'Arus kas',
  rows: [
    ('Semua penjualan', rpOrDash(r.totalSales)),
    ('Semua biaya', rpOrDash(-r.cashOut)),
  ],
  totalLabel: 'Selisih kas',
  totalValue: rpOrDash(r.cashFlow),
  footer:
      'Belanja bahan dicatat sebagai kas keluar. Di laba, yang dihitung cuma HPP barang yang laku, '
      'jadi tidak dobel.',
);

SummaryCard? deliveryPanel(BepReport r) => r.deliveries.isEmpty
    ? null
    : SummaryCard(
        title: 'Ongkir delivery',
        rows: [
          ('Order delivery', '${r.deliveries.length}'),
          ('Rata-rata per order', rpOrDash(r.deliveryFeeAverage)),
          if (r.deliveryFeeMissing > 0)
            ('Ongkir belum diisi', '${r.deliveryFeeMissing} order'),
        ],
        totalLabel: 'Total ongkir',
        totalValue: rpOrDash(r.deliveryFeeTotal),
        footer:
            'Ongkir dibayar pelanggan dan ikut total struk, tapi tidak masuk BEP '
            'atau laba. Bayaran driver catat di menu Biaya ya.',
      );

SummaryCard biayaTetapPanel(BepReport r) => SummaryCard(
  title: 'Rincian biaya tetap',
  rows: [
    ('Biaya tetap tercatat', rpOrDash(r.fixedExpenses)),
    ('Tagihan PLN', rpOrDash(r.plnBill)),
    ('Listrik alat (masuk HPP)', rpOrDash(-r.variableElectricity)),
    ('Listrik tetap', rpOrDash(r.fixedElectricityCost)),
  ],
  totalLabel: 'Total biaya tetap',
  totalValue: rpOrDash(r.fixedCost),
  footer:
      'Buka ${r.daysOpen} hari, tarif listrik Rp${formatSen(r.tariffSenPerKwh)}/kWh.',
);

/// Laba per produk: siapa yang paling banyak menutup biaya tetap.
BepTabContent labaTab(BepReport report) {
  final r = report;
  final rows =
      [
        for (final p in r.products)
          if (!p.hppMissing) p,
      ]..sort(
        (a, b) =>
            (b.sales - b.variableCost).compareTo(a.sales - a.variableCost),
      );
  final cm = r.bep.contributionMargin;
  return (
    table: DataTableCard(
      columns: const [
        PosColumn('Produk'),
        PosColumn('Terjual', width: 72, alignEnd: true, optional: true),
        PosColumn('Penjualan', width: 112, alignEnd: true),
        PosColumn('HPP terjual', width: 112, alignEnd: true, optional: true),
        PosColumn('Margin', width: 112, alignEnd: true),
        PosColumn('Porsi margin', width: 112, alignEnd: true, optional: true),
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
            NameCell(p.name),
            NumText(formatThousands(p.qtySold)),
            NumText(formatRupiah(p.sales)),
            NumText(formatRupiah(p.variableCost)),
            NumText(formatRupiah(m), strong: true),
            if (cm <= 0)
              NumText('—')
            else
              ShareBar(
                label: formatBp(ratioBp(m, cm)),
                fraction: ratioBp(m, cm) / 10000,
              ),
          ],
        );
      },
    ),
    side: [labaPanel(r)],
  );
}

/// Per hari: target BEP harian dan sisa biaya tetap yang belum tertutup margin.
BepTabContent harianTab(BepReport report) {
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
  final reached = target == null
      ? 0
      : days.where((d) => d.sales >= target).length;
  final total = days.fold(0, (s, d) => s + d.sales);
  return (
    table: DataTableCard(
      columns: const [
        PosColumn('Tanggal'),
        PosColumn('Penjualan', width: 116, alignEnd: true),
        PosColumn('HPP', width: 104, alignEnd: true, optional: true),
        PosColumn('Margin', width: 104, alignEnd: true, optional: true),
        PosColumn('% target', width: 80, alignEnd: true),
        PosColumn('Sisa biaya tetap', width: 128, alignEnd: true),
      ],
      rowCount: days.length,
      rowBuilder: (i) {
        final d = days[i];
        final pct = progressBp(d.sales, target);
        final ok = pct != null && pct >= 10000;
        return PosRow(
          cells: [
            NumText(_date(d.date), strong: true),
            NumText(formatRupiah(d.sales), strong: true),
            NumText(formatRupiah(d.variableCost)),
            NumText(formatRupiah(d.contributionMargin)),
            if (pct == null)
              NumText('—')
            else
              PosBadge(
                '${(pct + 50) ~/ 100}%',
                tone: ok ? PosBadgeTone.success : PosBadgeTone.warning,
                solid: true,
              ),
            if (remaining[i] <= 0)
              const PosBadge(
                'Balik modal',
                tone: PosBadgeTone.success,
                solid: true,
              )
            else
              NumText(formatRupiah(remaining[i])),
          ],
        );
      },
    ),
    side: [
      // Grafik batang yang sama dengan Laporan penjualan.
      TitledCard(
        title: 'Penjualan per hari',
        trailing: 'Ketuk batang untuk detail',
        child: SalesBarChart(
          height: 160,
          bars: [
            for (final d in days) (label: '${d.date.day}', value: d.sales),
          ],
          format: formatRupiah,
        ),
      ),
      SummaryCard(
        title: 'Ringkasan harian',
        rows: [
          ('Target BEP harian', rpOrDash(target)),
          (
            'Rata-rata penjualan',
            days.isEmpty ? '—' : formatRupiah(total ~/ days.length),
          ),
          ('Hari tembus target', '$reached dari ${days.length} hari'),
        ],
        totalLabel: 'Balik modal',
        totalValue: paidOff == null
            ? 'Belum'
            : '${paidOff.day} ${formatMonth(paidOff)}',
        footer:
            'Sisa biaya tetap itu biaya tetap bulan ini dikurangi margin kontribusi '
            'yang sudah terkumpul sampai hari itu.',
      ),
    ],
  );
}

/// Uang masuk vs keluar per hari, dengan saldo berjalan.
BepTabContent arusKasTab(BepReport report) {
  final r = report;
  final days = pastDays(r);
  final out = r.cashOutByDay;
  final byCategory = <String, int>{};
  for (final e in r.expenses) {
    byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
  }
  final balance = <int>[];
  var running = 0;
  for (final d in days) {
    running += d.sales - (out[d.date] ?? 0);
    balance.add(running);
  }
  return (
    table: DataTableCard(
      columns: const [
        PosColumn('Tanggal'),
        PosColumn('Masuk', width: 112, alignEnd: true),
        PosColumn('Keluar', width: 112, alignEnd: true),
        PosColumn('Selisih', width: 120, alignEnd: true, optional: true),
        PosColumn('Saldo berjalan', width: 128, alignEnd: true),
        PosColumn('Status', width: 88, optional: true),
      ],
      rowCount: days.length,
      rowBuilder: (i) {
        final d = days[i];
        final o = out[d.date] ?? 0;
        return PosRow(
          cells: [
            NumText(_date(d.date), strong: true),
            NumText(formatRupiah(d.sales)),
            NumText(formatRupiah(o)),
            NumText(_signed(d.sales - o)),
            NumText(formatRupiah(balance[i]), strong: true),
            // Sama seperti tab Harian: status berupa badge solid, bukan warna teks.
            d.sales >= o
                ? const PosBadge(
                    'Surplus',
                    tone: PosBadgeTone.success,
                    solid: true,
                  )
                : const PosBadge(
                    'Defisit',
                    tone: PosBadgeTone.danger,
                    solid: true,
                  ),
          ],
        );
      },
    ),
    side: [
      arusKasPanel(r),
      _breakdown(
        'Kas keluar per kategori',
        byCategory,
        r.cashOut,
        empty: 'Belum ada biaya.',
      ),
    ],
  );
}

/// Estimasi vs aktual biaya per porsi tiap bahan dan alat.
BepTabContent biayaVariabelTab(BepReport report) {
  final r = report;
  final rows = r.consumables;
  final bought = rows.fold(0, (s, u) => s + u.totalPurchased);
  return (
    table: DataTableCard(
      columns: const [
        PosColumn('Bahan / alat'),
        PosColumn('Estimasi', width: 96, alignEnd: true),
        PosColumn('Dibeli', width: 104, alignEnd: true, optional: true),
        PosColumn('Terjual', width: 80, alignEnd: true, optional: true),
        PosColumn('Aktual', width: 88, alignEnd: true),
        PosColumn('Selisih', width: 96, alignEnd: true, optional: true),
        PosColumn('Status', width: 88, optional: true),
      ],
      rowCount: rows.length,
      empty: const EmptyState(
        title: 'Belum ada bahan',
        message: 'Tambah di menu Bahan.',
      ),
      rowBuilder: (i) {
        final u = rows[i];
        final est = u.estimatedCostPerPortion;
        final act = u.actualCostPerPortion;
        final diff = est == null || act == null ? null : act - est;
        return PosRow(
          cells: [
            NameCell(
              u.consumable.name,
              caption: u.unitsPurchased == 0
                  ? u.consumable.kind.label
                  : '${u.consumable.kind.label}, ${u.unitsPurchased}× beli',
            ),
            NumText(rpOrDash(est)),
            NumText(formatRupiah(u.totalPurchased)),
            NumText(formatThousands(u.weightedPortionsSold)),
            NumText(rpOrDash(act), strong: true),
            NumText(diff == null ? '—' : _signed(diff)),
            // Aktual di atas estimasi = lebih boros dari resep.
            if (u.consumable.includedInRent)
              PosBadge(
                u.overQuota ? 'Lewat jatah' : 'Sewa',
                tone: u.overQuota ? PosBadgeTone.warning : PosBadgeTone.neutral,
                solid: u.overQuota,
              )
            else if (diff == null)
              NumText('—')
            // Selisih kecil (di bawah 5% estimasi) masih wajar, bukan boros.
            else if (est != null && diff * 100 > est * 5)
              const PosBadge('Boros', tone: PosBadgeTone.warning, solid: true)
            else
              const PosBadge('Sesuai', tone: PosBadgeTone.success, solid: true),
          ],
        );
      },
    ),
    side: [
      SummaryCard(
        title: 'Belanja vs HPP',
        rows: [
          ('Belanja bahan tertaut', formatRupiah(bought)),
          ('HPP terjual', formatRupiah(r.variableCost)),
        ],
        totalLabel: 'Selisih',
        totalValue: formatRupiah(bought - r.variableCost),
        footer:
            'Estimasi dan aktual dihitung per porsi. Kalau selisihnya plus, bisa jadi stok masih sisa atau pemakaian lebih '
            'boros dari resep. Cek isi kemasan atau porsi per unit di Bahan & alat.',
      ),
      _breakdown(
        'Belanja per bahan',
        {for (final u in rows) u.consumable.name: u.totalPurchased},
        bought,
        empty: 'Belum ada belanja yang ditautkan ke bahan.',
      ),
    ],
  );
}

/// Pengeluaran biaya tetap dikelompokkan per item.
BepTabContent biayaTetapTab(BepReport report) {
  final r = report;
  final groups =
      <String, ({String category, int count, int total, bool pln})>{};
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
  final rows = groups.entries.toList()
    ..sort((a, b) => b.value.total.compareTo(a.value.total));
  final totalFixed = rows.fold(0, (s, e) => s + e.value.total);
  final byCategory = <String, int>{};
  for (final e in rows) {
    byCategory[e.value.category] =
        (byCategory[e.value.category] ?? 0) + e.value.total;
  }
  return (
    table: DataTableCard(
      columns: const [
        PosColumn('Item'),
        PosColumn('Dicatat', width: 80, alignEnd: true, optional: true),
        PosColumn('Total', width: 120, alignEnd: true),
        PosColumn('Porsi', width: 112, alignEnd: true, optional: true),
      ],
      rowCount: rows.length,
      empty: const EmptyState(
        title: 'Belum ada biaya tetap',
        message: 'Catat sewa, gaji, internet, atau listrik di menu Biaya sebagai Biaya Tetap.',
      ),
      rowBuilder: (i) {
        final MapEntry(key: name, value: g) = rows[i];
        return PosRow(
          cells: [
            // Kategori di bawah nama (seperti kurir di tab Delivery), bukan kolom yang melayang.
            NameCell(
              name,
              caption: g.pln
                  ? '${g.category}, tagihan PLN dipotong listrik alat'
                  : g.category,
            ),
            NumText('${g.count}×'),
            NumText(formatRupiah(g.total), strong: true),
            ShareBar(
              label: formatBp(ratioBp(g.total, totalFixed)),
              fraction: totalFixed <= 0 ? 0 : g.total / totalFixed,
            ),
          ],
        );
      },
    ),
    side: [
      biayaTetapPanel(r),
      _breakdown(
        'Biaya tetap per kategori',
        byCategory,
        totalFixed,
        empty: 'Belum ada biaya tetap.',
      ),
    ],
  );
}

BepTabContent deliveryTab(BepReport report) {
  final r = report;
  final rows = r.deliveries;
  return (
    table: DataTableCard(
      columns: const [
        PosColumn('No. struk'),
        PosColumn('Makanan', width: 112, alignEnd: true, optional: true),
        PosColumn('Ongkir', width: 112, alignEnd: true),
        PosColumn('Status', width: 104, optional: true),
      ],
      rowCount: rows.length,
      empty: const EmptyState(
        title: 'Belum ada order delivery',
        message: 'Order delivery bulan ini bakal muncul di sini.',
      ),
      rowBuilder: (i) {
        final d = rows[i];
        return PosRow(
          cells: [
            NameCell(
              d.receiptNo,
              caption: '${_date(d.date)}, ${d.courier ?? 'kurir belum diisi'}',
            ),
            NumText(formatRupiah(d.foodTotal)),
            NumText(d.fee == null ? '—' : formatRupiah(d.fee!), strong: true),
            d.fee == null
                ? const PosBadge(
                    'Belum diisi',
                    tone: PosBadgeTone.warning,
                    solid: true,
                  )
                : const PosBadge(
                    'Terisi',
                    tone: PosBadgeTone.success,
                    solid: true,
                  ),
          ],
        );
      },
    ),
    side: [
      ?deliveryPanel(r),
      if (r.deliveries.isNotEmpty)
        _breakdown(
          'Ongkir per kurir',
          r.deliveryFeeByCourier,
          r.deliveryFeeTotal,
        ),
    ],
  );
}
