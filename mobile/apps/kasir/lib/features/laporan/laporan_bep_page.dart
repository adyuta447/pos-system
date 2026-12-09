import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import '../pengaturan/settings_forms.dart';
import 'bep_detail_tabs.dart';
import 'bep_export.dart';

/// Laporan BEP per bulan: ringkasan, arus kas vs laba, BEP per produk, dan ekspor Excel.
class LaporanBepPage extends ConsumerStatefulWidget {
  const LaporanBepPage({super.key});

  @override
  ConsumerState<LaporanBepPage> createState() => _LaporanBepPageState();
}

class _LaporanBepPageState extends ConsumerState<LaporanBepPage> {
  BepPeriod _period = (
    start: DateTime(DateTime.now().year, DateTime.now().month),
    end: periodEndFrom(DateTime(DateTime.now().year, DateTime.now().month)),
  );
  var _exporting = false;
  var _tab = BepDetailTab.ringkasan;

  /// Panel rincian terbuka? null = otomatis: terbuka bila tabelnya masih muat di sampingnya.
  bool? _detailOpen;

  /// Pilih satu tanggal (dialog yang sama dengan Pengeluaran): laporan dihitung satu bulan sampai
  /// sehari sebelum tanggal itu, mis. pilih 1 Des → 1 Nov sampai 30 Nov.
  Future<void> _pickPeriod() async {
    // Besok = batas: tanggal itu menutup periode di hari ini, jadi periode tidak pernah masuk masa depan.
    final tomorrow = dateOnly(DateTime.now()).add(const Duration(days: 1));
    final next = _period.end.add(const Duration(days: 1));
    final picked = await showPosPeriodPicker(
      context,
      title: 'Laporan sampai sebelum tanggal',
      initial: next.isAfter(tomorrow) ? tomorrow : next,
      lastDate: tomorrow,
      rangeFor: (d) => (
        start: periodStartBefore(d),
        end: d.subtract(const Duration(days: 1)),
      ),
      format: formatShortDate,
    );
    if (picked == null || !mounted) return;
    setState(
      () => _period = (
        start: periodStartBefore(picked),
        end: picked.subtract(const Duration(days: 1)),
      ),
    );
  }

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
      await showNotice(context, title: 'Laporan tersimpan', message: saved);
    } on Exception catch (e) {
      if (mounted) {
        await showNotice(
          context,
          title: 'Gagal ekspor Excel',
          message: '$e',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(bepReportProvider(_period));
    final report = async.value;
    final header = PageHeader(
      title: 'Laporan BEP',
      subtitle: bepPeriodLabel(_period.start, _period.end),
      trailing: [
        PermissionGate(
          permission: Permission.manageProducts,
          child: HeaderButton(
            label: 'Bahan & alat',
            icon: LucideIcons.wheat,
            onPressed: () => context.go('/bahan'),
          ),
        ),
        HeaderButton.pickDate(onPressed: _pickPeriod),
        PermissionGate(
          permission: Permission.manageSettings,
          child: HeaderButton(
            label: 'Atur BEP',
            icon: LucideIcons.slidersHorizontal,
            onPressed: () => showPosDialog<void>(
              context: context,
              builder: (_) => const _BepSettingsDialog(),
            ),
          ),
        ),
        HeaderButton.primary(
          label: _exporting ? 'Menyiapkan…' : 'Ekspor Excel',
          shortLabel: 'Ekspor',
          icon: LucideIcons.fileSpreadsheet,
          onPressed: report == null || _exporting
              ? null
              : () => _export(report),
        ),
      ],
    );
    if (report == null) {
      return Column(
        children: [
          header,
          const Divider(),
          const Expanded(child: Center(child: CircularProgressIndicator())),
        ],
      );
    }
    final content = _content(report);
    return LayoutBuilder(
      builder: (context, box) {
        final hasDetail = content.side.isNotEmpty;
        final listWidth =
            box.maxWidth - PosBreakpoints.sidePanel(context) - 1 - 48;
        final compact = PosBreakpoints.isCompact(context);
        // Layar sempit: rincian tertutup dulu; dibuka dengan tombol Rincian.
        final open =
            hasDetail &&
            (_detailOpen ??
                (!compact &&
                    content.table.essentialWidth(
                          DataTableCard.fontScale(context),
                        ) <=
                        listWidth));
        final panel = DetailPanel(
          title: 'Rincian',
          subtitle: _tab.label,
          onClose: () => setState(() => _detailOpen = false),
          children: content.side,
        );
        // Layar sempit: rincian mengganti daftar (bukan menghimpit tabel); X kembali ke tabel.
        if (open && compact) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) setState(() => _detailOpen = false);
            },
            child: Column(
              children: [
                header,
                const Divider(),
                Expanded(child: panel),
              ],
            ),
          );
        }
        return SplitLayout(
          header: header,
          left: _ReportList(
            report: report,
            tab: _tab,
            onTab: (t) => setState(() => _tab = t),
            table: content.table,
            onOpenDetail: hasDetail && !open
                ? () => setState(() => _detailOpen = true)
                : null,
          ),
          right: open ? panel : null,
        );
      },
    );
  }

  /// Tabel dan kartu rincian untuk tab yang sedang dipilih.
  BepTabContent _content(BepReport r) => switch (_tab) {
    BepDetailTab.ringkasan => (
      table: _productTable(r),
      side: [
        labaPanel(r),
        arusKasPanel(r),
        ?deliveryPanel(r),
        biayaTetapPanel(r),
      ],
    ),
    BepDetailTab.laba => labaTab(r),
    BepDetailTab.harian => harianTab(r),
    BepDetailTab.arusKas => arusKasTab(r),
    BepDetailTab.variabel => biayaVariabelTab(r),
    BepDetailTab.tetap => biayaTetapTab(r),
    BepDetailTab.delivery => deliveryTab(r),
  };
}

/// Sisi kiri: kartu ringkasan, pilihan tab, dan tabel. [onOpenDetail] non-null
/// menampilkan tombol untuk membuka kembali panel rincian.
class _ReportList extends ConsumerWidget {
  const _ReportList({
    required this.report,
    required this.tab,
    required this.onTab,
    required this.table,
    required this.onOpenDetail,
  });
  final BepReport report;
  final BepDetailTab tab;
  final ValueChanged<BepDetailTab> onTab;
  final DataTableCard table;
  final VoidCallback? onOpenDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = report;
    final today = dateOnly(DateTime.now());
    final settings = ref.watch(settingsProvider).value;
    // Hanya bermakna selama periode masih berjalan; periode lampau tidak punya sisa hari.
    final left = today.isBefore(r.start) || today.isAfter(r.end)
        ? null
        : remainingDailyTarget(
            bepRupiah: r.bep.bepRupiah,
            salesSoFar: r.salesWithHpp,
            remainingOpenDays: openDaysBetween(
              today,
              r.end,
              workDaysPerWeek:
                  settings?.workDaysPerWeek ?? defaultWorkDaysPerWeek,
              closed: settings?.closedDates ?? const [],
            ),
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatRow(
            cards: [
              StatCard(
                label: 'Penjualan ber-HPP',
                value: rpOrDash(r.salesWithHpp),
              ),
              StatCard(
                label: 'Biaya tetap sebulan',
                value: rpOrDash(r.fixedCost),
              ),
              StatCard(label: 'BEP sebulan', value: rpOrDash(r.bep.bepRupiah)),
              StatCard(label: 'BEP sehari', value: rpOrDash(r.dailyBepRupiah)),
              if (left != null)
                StatCard(
                  label: 'Sisa target per hari',
                  value: left == 0 ? 'BEP tercapai' : rpOrDash(left),
                ),
              StatCard(label: 'Laba bulan ini', value: rpOrDash(r.profit)),
            ],
          ),
          for (final u in r.consumables.where((u) => u.overQuota)) ...[
            const SizedBox(height: 12),
            AlertBanner(
              '${u.consumable.name} lewat jatah sewa: terjual '
              '${formatThousands(u.weightedPortionsSold)} porsi, jatahnya cukup untuk '
              '${formatThousands(u.consumable.quotaPortions!)} porsi.',
              tone: AlertTone.warning,
            ),
          ],
          const SizedBox(height: 16),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: PosSegmented(
                  labels: [for (final t in BepDetailTab.values) t.label],
                  selected: tab.index,
                  onChanged: (i) => onTab(BepDetailTab.values[i]),
                ),
              ),
              if (onOpenDetail != null)
                PosButton.secondary(
                  label: 'Rincian',
                  icon: LucideIcons.panelRight,
                  size: PosButtonSize.sm,
                  onPressed: onOpenDetail,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(child: table),
        ],
      ),
    );
  }
}

/// Tabel produk di tab Ringkasan (hanya baca; HPP diatur di menu Produk).
DataTableCard _productTable(BepReport report) {
  final rows = report.products;
  return DataTableCard(
    columns: const [
      PosColumn('Produk'),
      PosColumn('Harga', width: 96, alignEnd: true),
      PosColumn('HPP', width: 96, alignEnd: true, optional: true),
      PosColumn('Margin', width: 96, alignEnd: true),
      PosColumn('Terjual', width: 72, alignEnd: true),
      PosColumn('BEP unit', width: 80, alignEnd: true, optional: true),
      PosColumn('Per hari', width: 72, alignEnd: true, optional: true),
      PosColumn('Status', width: 160),
    ],
    rowCount: rows.length,
    empty: const EmptyState(
      title: 'Belum ada produk',
      message: 'Tambah produk dan atur HPP-nya di menu Produk.',
    ),
    rowBuilder: (i) {
      final p = rows[i];
      final sold = p.qtySold + p.qtyWithoutHpp;
      return PosRow(
        cells: [
          NameCell(p.name),
          NumText(formatRupiah(p.price)),
          NumText(rpOrDash(p.hpp)),
          NumText(rpOrDash(p.marginPerUnit), strong: true),
          NumText(formatThousands(sold), strong: true),
          NumText(
            p.bepUnits == null ? '—' : formatThousands(p.bepUnits!),
            strong: true,
          ),
          NumText(
            p.bepUnitsPerDay == null ? '—' : formatThousands(p.bepUnitsPerDay!),
          ),
          // Kondisi HPP produk sebagai status di kolomnya sendiri, bukan badge yang menyempil di nama.
          if (p.hppMissing)
            const PosBadge(
              'Belum ada HPP',
              tone: PosBadgeTone.warning,
              solid: true,
            )
          else if (p.qtyWithoutHpp > 0)
            const PosBadge(
              'HPP belum lengkap',
              tone: PosBadgeTone.warning,
              solid: true,
            )
          else if (p.bepUnits == null)
            const PosBadge('Jual rugi', tone: PosBadgeTone.danger, solid: true)
          else
            const PosBadge('OK', tone: PosBadgeTone.success, solid: true),
        ],
      );
    },
  );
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
      formKey: _form,
      dirty: dirty,
      busy: _saving,
      body: BepFields(
        draft: draft,
        onChanged: (s) => setState(() => _draft = s),
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        PosButton.primary(
          label: _saving ? 'Menyimpan…' : 'Simpan',
          size: PosButtonSize.md,
          onPressed: dirty && !_saving ? _save : null,
        ),
      ],
    );
  }
}
