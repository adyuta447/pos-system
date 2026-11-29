import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import '../pengaturan/settings_forms.dart';
import '../produk/consumable_dialog.dart';
import '../produk/hpp_form.dart';
import 'bep_detail_tabs.dart';
import 'bep_export.dart';

String _rp(int? v) => rpOrDash(v);

/// Laporan BEP per bulan: ringkasan, arus kas vs laba, BEP per produk, dan ekspor Excel.
class LaporanBepPage extends ConsumerStatefulWidget {
  const LaporanBepPage({super.key});

  @override
  ConsumerState<LaporanBepPage> createState() => _LaporanBepPageState();
}

class _LaporanBepPageState extends ConsumerState<LaporanBepPage> {
  var _month = DateTime(DateTime.now().year, DateTime.now().month);
  var _exporting = false;
  var _tab = BepDetailTab.ringkasan;

  void _shift(int months) => setState(() => _month = DateTime(_month.year, _month.month + months));

  Future<void> _export(BepReport report) async {
    setState(() => _exporting = true);
    try {
      final settings = ref.read(settingsProvider).value;
      final saved = await exportBepExcel(
        report,
        storeName: settings?.storeName ?? '',
        brandColor: settings?.brandColor,
      );
      if (!mounted || saved == null) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Laporan tersimpan: $saved')));
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal ekspor Excel: $e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;
    final async = ref.watch(monthReportProvider(_month));
    final report = async.value;
    final header = PageHeader(
      title: 'Laporan BEP',
      subtitle:
          '${formatMonth(_month)}${isCurrent ? ' · berjalan' : ''} · tap produk untuk atur resep',
      trailing: [
        PermissionGate(
          permission: Permission.manageProducts,
          child: PosButton.secondary(
            label: 'Bahan baku & alat',
            icon: LucideIcons.wheat,
            size: PosButtonSize.sm,
            onPressed: () =>
                showDialog<void>(context: context, builder: (_) => const ConsumableDialog()),
          ),
        ),
        IconButton(
          tooltip: 'Bulan sebelumnya',
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => _shift(-1),
        ),
        IconButton(
          tooltip: 'Bulan berikutnya',
          icon: const Icon(LucideIcons.chevronRight),
          onPressed: isCurrent ? null : () => _shift(1),
        ),
        PermissionGate(
          permission: Permission.manageSettings,
          child: PosButton.secondary(
            label: 'Atur BEP',
            icon: LucideIcons.slidersHorizontal,
            size: PosButtonSize.sm,
            onPressed: () =>
                showDialog<void>(context: context, builder: (_) => const _BepSettingsDialog()),
          ),
        ),
        PosButton.primary(
          label: _exporting ? 'Menyiapkan…' : 'Ekspor Excel',
          icon: LucideIcons.fileSpreadsheet,
          size: PosButtonSize.sm,
          onPressed: report == null || _exporting ? null : () => _export(report),
        ),
      ],
    );
    return Column(
      children: [
        header,
        const Divider(),
        Expanded(
          child: report == null
              ? const Center(child: CircularProgressIndicator())
              : _ReportBody(report: report, tab: _tab, onTab: (t) => setState(() => _tab = t)),
        ),
      ],
    );
  }
}

class _ReportBody extends ConsumerWidget {
  const _ReportBody({required this.report, required this.tab, required this.onTab});
  final BepReport report;
  final BepDetailTab tab;
  final ValueChanged<BepDetailTab> onTab;

  Future<void> _applyHpp(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => PosFormDialog(
        title: 'Pakai HPP sekarang?',
        body: Text(
          'Penjualan yang terjadi sebelum HPP diatur akan memakai HPP produk saat ini, supaya '
          'ikut dihitung di BEP dan laba. Penjualan yang sudah punya HPP tidak berubah.',
          style: PosText.bodyMuted.copyWith(height: 1.5),
        ),
        actions: [
          PosButton.secondary(
            label: 'Batal',
            size: PosButtonSize.md,
            onPressed: () => Navigator.pop(d, false),
          ),
          PosButton.primary(
            label: 'Pakai HPP sekarang',
            size: PosButtonSize.md,
            onPressed: () => Navigator.pop(d, true),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final n = await ref.read(bepRepositoryProvider).applyCurrentHppToUnsnapshotted();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$n item penjualan kini memakai HPP.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = report;
    final notSet = [
      for (final p in r.products)
        if (p.hppMissing) p,
    ];
    final soldBefore = [
      for (final p in r.products)
        if (!p.hppMissing && p.qtyWithoutHpp > 0) p,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (notSet.isNotEmpty) ...[
            _Warning(
              '${notSet.length} produk HPP belum diatur: ${notSet.map((p) => p.name).join(', ')}. '
              'Tap produknya di tabel untuk atur resep.',
            ),
            const SizedBox(height: 8),
          ],
          if (soldBefore.isNotEmpty) ...[
            _Warning(
              '${soldBefore.length} produk terjual sebelum HPP diatur. Penjualan '
              '${formatRupiah(soldBefore.fold(0, (s, p) => s + p.salesWithoutHpp))} '
              'belum dihitung di BEP dan laba.',
              action: PosButton.secondary(
                label: 'Pakai HPP sekarang',
                size: PosButtonSize.sm,
                onPressed: () => _applyHpp(context, ref),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (r.fixedCost == 0) ...[
            const _Warning(
              'Biaya tetap bulan ini Rp0, jadi BEP belum berarti. Catat sewa, gaji, internet, '
              'atau listrik di Pengeluaran dengan jenis Biaya Tetap.',
            ),
            const SizedBox(height: 8),
          ],
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: StatCard(label: 'Penjualan ber-HPP', value: _rp(r.salesWithHpp)),
              ),
              Expanded(
                child: StatCard(label: 'Biaya tetap / bulan', value: _rp(r.fixedCost)),
              ),
              Expanded(
                child: StatCard(label: 'BEP penjualan / bulan', value: _rp(r.bep.bepRupiah)),
              ),
              Expanded(
                child: StatCard(label: 'BEP penjualan / hari', value: _rp(r.dailyBepRupiah)),
              ),
              Expanded(
                child: StatCard(label: 'Laba bulan ini', value: _rp(r.profit)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PosSegmented(
            labels: [for (final t in BepDetailTab.values) t.label],
            selected: tab.index,
            onChanged: (i) => onTab(BepDetailTab.values[i]),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: switch (tab) {
              BepDetailTab.ringkasan => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Expanded(child: _ProductTable(report: r)),
                  SizedBox(
                    width: 300,
                    child: ListView(
                      children: [
                        labaPanel(r),
                        const SizedBox(height: 12),
                        arusKasPanel(r),
                        if (deliveryPanel(r) case final d?) ...[const SizedBox(height: 12), d],
                        const SizedBox(height: 12),
                        biayaTetapPanel(r),
                      ],
                    ),
                  ),
                ],
              ),
              BepDetailTab.laba => LabaTab(report: r),
              BepDetailTab.harian => HarianTab(report: r),
              BepDetailTab.arusKas => ArusKasTab(report: r),
              BepDetailTab.variabel => BiayaVariabelTab(report: r),
              BepDetailTab.tetap => BiayaTetapTab(report: r),
              BepDetailTab.delivery => DeliveryTab(report: r),
            },
          ),
        ],
      ),
    );
  }
}

class _ProductTable extends ConsumerWidget {
  const _ProductTable({required this.report});
  final BepReport report;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = report.products;
    final products = ref.watch(productsProvider).value ?? const <ProductView>[];
    return DataTableCard(
      columns: const [
        PosColumn('Produk'),
        PosColumn('Harga', width: 84, alignEnd: true),
        PosColumn('HPP', width: 84, alignEnd: true),
        PosColumn('Margin', width: 84, alignEnd: true),
        PosColumn('Terjual', width: 64, alignEnd: true),
        PosColumn('BEP unit', width: 72, alignEnd: true),
        PosColumn('Per hari', width: 64, alignEnd: true),
      ],
      rowCount: rows.length,
      empty: const EmptyState(
        title: 'Belum ada produk',
        message: 'Tambahkan produk dan atur HPP-nya di menu Produk.',
      ),
      rowBuilder: (i) {
        final p = rows[i];
        final sold = p.qtySold + p.qtyWithoutHpp;
        final product = products.where((x) => x.id == p.productId).firstOrNull;
        return PosRow(
          onTap: product == null ? null : () => showHppForm(context, ref, product),
          cells: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: PosText.body.copyWith(fontWeight: FontWeight.w500)),
                if (p.hppMissing)
                  Text('HPP belum diatur', style: PosText.caption.copyWith(color: PosColors.amber))
                else if (p.qtyWithoutHpp > 0)
                  Text(
                    '${p.qtyWithoutHpp} terjual sebelum HPP diatur',
                    style: PosText.caption.copyWith(color: PosColors.amber),
                  )
                else if (p.bepUnits == null)
                  Text(
                    'Harga tidak menutup HPP',
                    style: PosText.caption.copyWith(color: PosColors.red),
                  ),
              ],
            ),
            Text(formatRupiah(p.price), style: PosText.bodyMuted),
            Text(_rp(p.hpp), style: PosText.bodyMuted),
            Text(_rp(p.marginPerUnit), style: PosText.bodyStrong),
            Text('$sold', style: PosText.bodyStrong),
            Text(p.bepUnits?.toString() ?? '—', style: PosText.bodyStrong),
            Text(p.bepUnitsPerDay?.toString() ?? '—', style: PosText.bodyMuted),
          ],
        );
      },
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning(this.text, {this.action});
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: PosColors.amberBg, borderRadius: BorderRadius.circular(10)),
      child: Row(
        spacing: 10,
        children: [
          const Icon(LucideIcons.triangleAlert, size: 18, color: PosColors.amber),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: PosText.body.copyWith(color: PosColors.amber),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// Kartu kecil di layar kasir: "Hari ini: X% menuju BEP harian". Tap membuka Laporan BEP.
class DailyBepCard extends ConsumerWidget {
  const DailyBepCard({super.key, this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final report = ref.watch(monthReportProvider(DateTime(now.year, now.month))).value;
    final today = report?.dayOf(now)?.sales ?? 0;
    final target = report?.dailyBepRupiah;
    final pct = progressBp(today, target);
    final reached = pct != null && pct >= 10000;
    final text = pct == null
        ? 'BEP harian belum bisa dihitung'
        : 'Hari ini: ${(pct + 50) ~/ 100}% menuju BEP harian';
    return Tooltip(
      message: target == null
          ? 'Atur HPP produk dan catat biaya tetap untuk melihat target harian'
          : 'Penjualan ${formatRupiah(today)} dari target ${formatRupiah(target)}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: reached ? PosColors.greenBg : PosColors.subtle,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Icon(
                reached ? LucideIcons.circleCheck : LucideIcons.target,
                size: 16,
                color: reached ? PosColors.green : PosColors.muted,
              ),
              Text(
                text,
                style: PosText.body.copyWith(
                  fontWeight: FontWeight.w500,
                  color: reached ? PosColors.green : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BepSettingsDialog extends ConsumerStatefulWidget {
  const _BepSettingsDialog();

  @override
  ConsumerState<_BepSettingsDialog> createState() => _BepSettingsDialogState();
}

class _BepSettingsDialogState extends ConsumerState<_BepSettingsDialog> {
  final _form = GlobalKey<FormState>();
  StoreSettings? _draft;
  var _saving = false;

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(settingsRepositoryProvider).save(draft);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(settingsProvider).value;
    if (saved == null) {
      return const PosFormDialog(
        title: 'Pengaturan BEP',
        body: Center(child: CircularProgressIndicator()),
        actions: [],
      );
    }
    final draft = _draft ??= saved;
    final dirty = draft != saved;
    return PosFormDialog(
      title: 'Pengaturan BEP',
      maxWidth: 480,
      body: Form(
        key: _form,
        child: BepFields(draft: draft, onChanged: (s) => setState(() => _draft = s)),
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        PosButton.primary(
          label: _saving ? 'Menyimpan…' : 'Simpan',
          onPressed: dirty && !_saving ? _save : null,
        ),
      ],
    );
  }
}
