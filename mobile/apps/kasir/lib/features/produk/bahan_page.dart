import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import 'consumable_form.dart';

class BahanPage extends ConsumerStatefulWidget {
  const BahanPage({super.key});

  @override
  ConsumerState<BahanPage> createState() => _BahanPageState();
}

class _BahanPageState extends ConsumerState<BahanPage> {
  String _query = '';
  int _filter = 0;
  String? _selectedId;

  @override
  Widget build(BuildContext context) => PhoneFab(
    fab: PermissionGate(
      permission: Permission.manageProducts,
      child: PosFab(label: 'Tambah', onPressed: _edit),
    ),
    child: _content(context),
  );

  Widget _content(BuildContext context) {
    final items =
        ref.watch(consumablesProvider).value ?? const <ConsumableView>[];
    final tariff =
        ref.watch(settingsProvider).value?.plnTariffSen ?? defaultPlnTariffSen;
    final q = _query.trim().toLowerCase();
    final visible = [
      for (final c in items)
        if ((_filter == 0 || c.kind.index == _filter - 1) &&
            c.name.toLowerCase().contains(q))
          c,
    ];
    final selected = items.where((c) => c.id == _selectedId).firstOrNull;
    final dense = selected != null && PosBreakpoints.isCompact(context);
    int count(ConsumableKind k) => items.where((c) => c.kind == k).length;

    return ListDetailLayout(
      onCloseDetail: () => setState(() => _selectedId = null),
      header: PageHeader(
        title: 'Bahan & alat',
        subtitle: 'Sekali isi, HPP produk ikut update',
        trailing: [
          SearchField(
            hint: 'Cari bahan atau alat…',
            width: 320,
            onChanged: (v) => setState(() => _query = v),
          ),
          if (!PosBreakpoints.isPhone(context))
            PermissionGate(
              permission: Permission.manageProducts,
              child: HeaderButton.primary(
                label: 'Tambah',
                icon: LucideIcons.plus,
                onPressed: _edit,
              ),
            ),
        ],
      ),
      list: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        child: Column(
          children: [
            StatRow(
              cards: [
                for (final k in ConsumableKind.values)
                  StatCard(label: k.label, value: '${count(k)}'),
              ],
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: PosSegmented(
                labels: [
                  'Semua',
                  for (final k in ConsumableKind.values) k.label,
                ],
                selected: _filter,
                onChanged: (i) => setState(() => _filter = i),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: DataTableCard(
                columns: [
                  const PosColumn('Nama'),
                  if (!dense)
                    const PosColumn('Jenis', width: 150, optional: true),
                  const PosColumn('Biaya', width: 260),
                ],
                rowCount: visible.length,
                empty: EmptyState(
                  title: items.isEmpty
                      ? 'Belum ada bahan atau alat'
                      : 'Tidak ditemukan',
                  message: items.isEmpty
                      ? 'Ketuk Tambah untuk mulai.'
                      : 'Coba kata kunci atau jenis lain.',
                ),
                rowBuilder: (i) {
                  final c = visible[i];
                  return PosRow(
                    selected: c.id == selected?.id,
                    // Tap baris yang sama lagi untuk menutup pratinjau.
                    onTap: () => setState(
                      () => _selectedId = c.id == _selectedId ? null : c.id,
                    ),
                    cells: [
                      NameCell(c.name),
                      if (!dense) Text(c.kind.label, style: PosText.bodyMuted),
                      Text(
                        consumableCostLabel(c, tariff, withToken: false),
                        style: PosText.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      detail: selected == null
          ? null
          : _BahanPreview(
              item: selected,
              tariff: tariff,
              onClose: () => setState(() => _selectedId = null),
              onEdit: () => _edit(selected),
              onDelete: () => _delete(selected),
            ),
    );
  }

  Future<void> _delete(ConsumableView c) async {
    final ok = await showConfirm(
      context,
      title: 'Hapus ${c.name}?',
      message:
          'Bahan ini dilepas dari semua produk, lalu HPP-nya dihitung ulang.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!ok) return;
    await ref.read(catalogRepositoryProvider).deleteConsumable(c.id);
    if (mounted) setState(() => _selectedId = null);
  }

  /// Tambah/ubah lewat dialog; panel samping hanya pratinjau.
  Future<void> _edit([ConsumableView? c]) async {
    final id = await showPosDialog<String>(
      context: context,
      builder: (_) => ConsumableForm(
        consumable: c,
        initialKind: _filter == 0 ? null : ConsumableKind.values[_filter - 1],
      ),
    );
    if (id != null && mounted) setState(() => _selectedId = id);
  }
}

class _BahanPreview extends StatelessWidget {
  final ConsumableView item;
  final int tariff;
  final VoidCallback onClose;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _BahanPreview({
    required this.item,
    required this.tariff,
    required this.onClose,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = item;
    final rows = <(String, String)>[
      switch (c.kind) {
        ConsumableKind.ingredient => ('Harga beli', formatRupiah(c.lastPrice)),
        ConsumableKind.yieldBased => (
          'Harga beli${c.unitLabel.isEmpty ? '' : ' per ${c.unitLabel}'}',
          formatRupiah(c.lastPrice),
        ),
        ConsumableKind.appliance => ('Daya', '${c.watt ?? 0} W'),
      },
      switch (c.kind) {
        ConsumableKind.ingredient => (
          'Isi kemasan',
          '${formatThousands(c.portionsPerUnit ?? 0)} ${c.unitLabel}',
        ),
        ConsumableKind.yieldBased => (
          'Cukup untuk',
          '${formatThousands(c.portionsPerUnit ?? 0)} porsi',
        ),
        ConsumableKind.appliance => (
          'Lama sekali pakai',
          '${c.cookMinutes ?? 0} menit',
        ),
      },
      if (c.monthlyQuota case final q?)
        (
          'Jatah sewa per bulan',
          '$q ${c.kind == ConsumableKind.appliance ? 'kWh' : c.unitLabel}',
        ),
      if (c.kind == ConsumableKind.appliance) ...[
        if (c.warmWatt > 0)
          ('Hangat', '${c.warmWatt} W, ${c.warmMinutes} menit'),
        ('Porsi per sekali pakai', '${c.portionsPerCook ?? 0} porsi'),
      ],
    ];
    return DetailPanel(
      title: c.name,
      subtitle: c.kind.label,
      onClose: onClose,
      footer: PermissionGate(
        permission: Permission.manageProducts,
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: PosButton.danger(
                label: 'Hapus',
                size: PosButtonSize.md,
                onPressed: onDelete,
              ),
            ),
            Expanded(
              child: PosButton.primary(
                label: 'Ubah',
                size: PosButtonSize.md,
                onPressed: onEdit,
              ),
            ),
          ],
        ),
      ),
      children: [
        consumableCostPreview(c, tariff),
        for (final (l, v) in rows) SummaryRow(l, v),
      ],
    );
  }
}
