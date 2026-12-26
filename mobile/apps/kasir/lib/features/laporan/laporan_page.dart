import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/period_filter.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import '../../app/tools_scope.dart';

class LaporanPage extends ConsumerStatefulWidget {
  const LaporanPage({super.key});

  @override
  ConsumerState<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends ConsumerState<LaporanPage> {
  var _preset = 0;
  var _period = presetPeriod(0);

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(transactionsByRangeProvider(_period));
    final report = SalesReport.build(
      list.value ?? const [],
      from: _period.from,
      to: _period.to,
      // Semua produk: tabel bisa diurutkan dari yang paling sedikit laku juga.
      top: null,
    );
    return Column(
      children: [
        PageHeader(
          leading: ToolsScope.backButton(context),
          title: 'Laporan penjualan',
          subtitle: periodLabel(_period),
          trailing: [
            PeriodFilter(
              period: _period,
              preset: _preset,
              onChanged: (period, preset) => setState(() {
                _period = period;
                _preset = preset;
              }),
            ),
          ],
        ),
        Expanded(
          child: PermissionGate(
            permission: Permission.viewReports,
            fallback: const EmptyState(
              title: 'Tidak ada akses',
              message: 'Akun ini belum punya akses ke laporan.',
            ),
            child: list.isLoading && !list.hasValue
                ? const PosSkeleton()
                : report.count == 0
                ? const EmptyState(
                    illustration: PosIllustration.historyEmpty,
                    title: 'Belum ada penjualan',
                    message:
                        'Laporan muncul begitu ada transaksi di periode ini.',
                  )
                : _ReportBody(report: report),
          ),
        ),
      ],
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({required this.report});
  final SalesReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    double share(int part) => r.sales == 0 ? 0 : part / r.sales;
    final phone = PosBreakpoints.isPhone(context);
    final bars = SalesBarChart(
      line: true,
      bars: [
        for (final b in r.bars)
          (
            label: r.hourly ? formatTime(b.start) : '${b.start.day}',
            value: b.amount,
          ),
      ],
      format: formatRupiah,
    );
    final chart = TitledCard(
      title: r.hourly ? 'Penjualan per jam' : 'Penjualan per hari',
      trailing: phone ? null : 'Ketuk grafik untuk detail',
      expand: true,
      // Batang terlalu rapat di HP: grafik digeser horizontal. LayoutBuilder hanya di HP karena
      // tablet mengukur tinggi intrinsik kartu ini.
      child: !phone
          ? bars
          : LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: math.max(box.maxWidth, 48 + r.bars.length * 36.0),
                  height: box.maxHeight,
                  child: bars,
                ),
              ),
            ),
    );
    final breakdowns = Column(
      spacing: 16,
      children: [
        BreakdownCard(
          title: 'Metode bayar',
          icons: [for (final m in PaymentMethod.values) m.icon],
          items: [
            for (final m in PaymentMethod.values)
              (
                m.label,
                formatRupiah(r.byMethod[m] ?? 0),
                share(r.byMethod[m] ?? 0),
              ),
          ],
        ),
        BreakdownCard(
          title: 'Tipe pesanan',
          icons: [for (final o in orderTypes) orderTypeIcon(o)],
          items: [
            for (final o in orderTypes)
              (
                o,
                formatRupiah(r.byOrderType[o] ?? 0),
                share(r.byOrderType[o] ?? 0),
              ),
          ],
        ),
      ],
    );
    return ListView(
      padding: EdgeInsets.all(phone ? 16 : 24),
      children: [
        StatRow(
          cards: [
            StatCard(
              icon: LucideIcons.trendingUp,
              label: 'Penjualan',
              value: formatRupiah(r.sales),
            ),
            StatCard(
              icon: LucideIcons.receipt,
              label: 'Transaksi',
              value: formatThousands(r.count),
            ),
            StatCard(
              icon: LucideIcons.calculator,
              label: 'Rata-rata',
              value: formatRupiah(r.average),
            ),
            StatCard(
              icon: LucideIcons.ban,
              label: 'Void',
              value: formatThousands(r.voidCount),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (phone) ...[
          SizedBox(height: 280, child: chart),
          const SizedBox(height: 16),
          breakdowns,
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Expanded(flex: 3, child: chart),
                Expanded(flex: 2, child: breakdowns),
              ],
            ),
          ),
        const SizedBox(height: 16),
        _TopProducts(report: r),
        if (r.tax > 0) ...[
          const SizedBox(height: 16),
          TitledCard(
            title: 'Pajak terkumpul',
            child: Column(
              spacing: 10,
              children: [
                SummaryRow('Penjualan', formatRupiah(r.sales)),
                SummaryRow('Pajak', formatRupiah(r.tax)),
                const Divider(),
                // Total transaksi selalu sudah termasuk pajak (inklusif maupun eksklusif).
                SummaryRow(
                  'Penjualan bersih',
                  formatRupiah(r.sales - r.tax),
                  strong: true,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Urutan tabel dan grafik produk.
enum _ProductSort {
  qty('Terlaris'),
  amount('Penjualan'),
  least('Paling sedikit'),
  name('Nama A–Z');

  final String label;
  const _ProductSort(this.label);

  /// Grafik memakai jumlah terjual, kecuali urutan penjualan/nama yang memakai Rupiah.
  bool get byQty => this == qty || this == least;
}

/// Produk terjual: pilihan urutan, grafik 10 teratas sesuai urutan, lalu tabel semua produk.
class _TopProducts extends StatefulWidget {
  const _TopProducts({required this.report});
  final SalesReport report;

  @override
  State<_TopProducts> createState() => _TopProductsState();
}

class _TopProductsState extends State<_TopProducts> {
  var _sort = _ProductSort.qty;

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    double share(int part) => r.sales == 0 ? 0 : part / r.sales;
    final phone = PosBreakpoints.isPhone(context);
    final products = [...r.topProducts]
      ..sort(
        (a, b) => switch (_sort) {
          _ProductSort.qty => b.qty.compareTo(a.qty),
          _ProductSort.amount => b.amount.compareTo(a.amount),
          _ProductSort.least => a.qty.compareTo(b.qty),
          _ProductSort.name => a.name.toLowerCase().compareTo(
            b.name.toLowerCase(),
          ),
        },
      );
    final top = products.take(10).toList();
    final chart = SalesBarChart(
      seriesLabel: _sort.byQty ? 'Terjual' : 'Penjualan',
      bars: [
        for (final p in top)
          (label: p.name, value: _sort.byQty ? p.qty : p.amount),
      ],
      format: _sort.byQty ? (v) => '${formatThousands(v)} porsi' : formatRupiah,
    );
    // Pilihan urutan, grafik, dan tabel berdiri sendiri-sendiri; urutan mengatur keduanya.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        PosSegmented(
          labels: [for (final s in _ProductSort.values) s.label],
          selected: _sort.index,
          onChanged: (i) => setState(() => _sort = _ProductSort.values[i]),
        ),
        if (top.isNotEmpty)
          TitledCard(
            title: 'Grafik produk',
            trailing: phone ? null : '10 produk teratas',
            // Grafik butuh tinggi pasti. HP: batang terlalu rapat untuk nama produk, jadi
            // grafik digeser horizontal.
            child: SizedBox(
              height: 260,
              child: !phone
                  ? chart
                  : LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: math.max(box.maxWidth, 48 + top.length * 72.0),
                          height: box.maxHeight,
                          child: chart,
                        ),
                      ),
                    ),
            ),
          ),
        TitledCard(
          title: 'Produk terlaris',
          trailing: phone ? null : 'Urut: ${_sort.label}',
          child: DataTableCard(
            shrinkWrap: true,
            columns: const [
              PosColumn('#', width: 44),
              PosColumn('Produk'),
              PosColumn('Terjual', width: 88, alignEnd: true),
              PosColumn('Penjualan', width: 116, alignEnd: true),
              PosColumn('Porsi penjualan', width: 140, optional: true),
            ],
            rowCount: products.length,
            rowBuilder: (i) {
              final p = products[i];
              return PosRow(
                cells: [
                  NumText('${i + 1}'),
                  NameCell(p.name),
                  NumText(formatThousands(p.qty)),
                  NumText(formatRupiah(p.amount), strong: true),
                  ShareBar(
                    label: formatBp((share(p.amount) * 10000).round()),
                    fraction: share(p.amount),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
