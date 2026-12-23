import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/period_filter.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';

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
    );
    return Column(
      children: [
        PageHeader(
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
        const Divider(),
        Expanded(
          child: PermissionGate(
            permission: Permission.viewReports,
            fallback: const EmptyState(
              title: 'Tidak ada akses',
              message: 'Akun ini belum punya akses ke laporan.',
            ),
            child: list.isLoading && !list.hasValue
                ? const Center(child: CircularProgressIndicator())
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
      trailing: phone ? null : 'Ketuk batang untuk detail',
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
            StatCard(label: 'Penjualan', value: formatRupiah(r.sales)),
            StatCard(label: 'Transaksi', value: formatThousands(r.count)),
            StatCard(label: 'Rata-rata', value: formatRupiah(r.average)),
            StatCard(label: 'Void', value: formatThousands(r.voidCount)),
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
        TitledCard(
          title: 'Produk terlaris',
          trailing: 'Urut dari yang paling laku',
          child: DataTableCard(
            shrinkWrap: true,
            columns: const [
              PosColumn('#', width: 44),
              PosColumn('Produk'),
              PosColumn('Terjual', width: 88, alignEnd: true),
              PosColumn('Penjualan', width: 116, alignEnd: true),
              PosColumn('Porsi penjualan', width: 140, optional: true),
            ],
            rowCount: r.topProducts.length,
            rowBuilder: (i) {
              final p = r.topProducts[i];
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
