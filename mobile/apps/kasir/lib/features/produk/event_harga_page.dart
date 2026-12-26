import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import '../../app/tools_scope.dart';
import 'event_harga_form.dart';

String _at(DateTime d) => '${formatShortDate(d)} ${formatTime(d)}';

String _endLabel(PriceEventRule e) => switch (e.endAt) {
  final end? => _at(end),
  null => 'Sampai dikembalikan',
};

/// Produk → Event Harga: daftar event dan rincian; tambah/ubah lewat dialog.
class EventHargaPage extends ConsumerStatefulWidget {
  const EventHargaPage({super.key});

  @override
  ConsumerState<EventHargaPage> createState() => _EventHargaPageState();
}

class _EventHargaPageState extends ConsumerState<EventHargaPage> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final events =
        ref.watch(priceEventsProvider).value ?? const <PriceEventRule>[];
    final now = ref.read(clockProvider)();
    final selected = events.where((e) => e.id == _selectedId).firstOrNull;
    int count(PriceEventStatus s) =>
        events.where((e) => eventStatusAt(e, now) == s).length;

    return Scaffold(
      body: PhoneFab(
        // Rincian punya tombol sendiri di bawah; tombol melayang akan menutupinya.
        fab: selected != null
            ? const SizedBox.shrink()
            : PermissionGate(
                permission: Permission.manageProducts,
                child: PosFab(label: 'Buat event', onPressed: _edit),
              ),
        child: ListDetailLayout(
          onCloseDetail: _close,
          header: PageHeader(
            leading: ToolsScope.backButton(context),
            title: 'Event Harga',
            subtitle: 'Harga sementara, harga normal tetap tersimpan',
            trailing: [
              if (!PosBreakpoints.isPhone(context))
                PermissionGate(
                  permission: Permission.manageProducts,
                  child: HeaderButton.primary(
                    label: 'Buat event',
                    shortLabel: 'Buat',
                    icon: LucideIcons.plus,
                    onPressed: _edit,
                  ),
                ),
            ],
          ),
          top: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
            child: Column(
              children: [
                StatRow(
                  cards: [
                    for (final s in PriceEventStatus.values)
                      StatCard(
                        icon: switch (s) {
                          PriceEventStatus.active => LucideIcons.badgePercent,
                          PriceEventStatus.scheduled =>
                            LucideIcons.calendarClock,
                          PriceEventStatus.ended => LucideIcons.circleCheck,
                        },
                        label: s.label,
                        value: '${count(s)}',
                      ),
                  ],
                ),
              ],
            ),
          ),
          list: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: DataTableCard(
              columns: const [
                PosColumn('Event'),
                PosColumn('Menu', width: 60, alignEnd: true),
                PosColumn('Status', width: 96),
              ],
              rowCount: events.length,
              empty: const EmptyState(
                illustration: PosIllustration.priceEventEmpty,
                title: 'Belum ada event harga',
                message: 'Ketuk Buat event untuk mengubah harga beberapa menu sekaligus.',
              ),
              rowBuilder: (i) {
                final e = events[i];
                return PosRow(
                  selected: e.id == selected?.id,
                  // Tap baris yang sama lagi untuk menutup rincian.
                  onTap: () => setState(
                    () => _selectedId = e.id == _selectedId ? null : e.id,
                  ),
                  cells: [
                    NameCell(
                      e.name,
                      caption: '${_at(e.startAt)} – ${_endLabel(e)}',
                    ),
                    NumText('${e.prices.length}', strong: true),
                    PriceEventBadge(eventStatusAt(e, now)),
                  ],
                );
              },
            ),
          ),
          detail: selected == null
              ? null
              : _EventDetail(
                  event: selected,
                  status: eventStatusAt(selected, now),
                  onClose: _close,
                  onEdit: () => _edit(selected),
                  onDelete: () => _delete(selected),
                  onEnd: () => ref
                      .read(priceEventRepositoryProvider)
                      .endNow(selected.id),
                ),
        ),
      ),
    );
  }

  void _close() => setState(() => _selectedId = null);

  Future<void> _delete(PriceEventRule e) async {
    final ok = await showConfirm(
      context,
      title: 'Hapus ${e.name}?',
      message: 'Menu di event ini kembali ke harga normal.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!ok) return;
    await ref.read(priceEventRepositoryProvider).delete(e.id);
    if (mounted) _close();
  }

  Future<void> _edit([PriceEventRule? e]) async {
    final id = await pushFormPage<String>(context, EventHargaForm(event: e));
    if (id != null && mounted) setState(() => _selectedId = id);
  }
}

class _EventDetail extends ConsumerWidget {
  final PriceEventRule event;
  final PriceEventStatus status;
  final VoidCallback onClose;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onEnd;
  const _EventDetail({
    required this.event,
    required this.status,
    required this.onClose,
    required this.onEdit,
    required this.onDelete,
    required this.onEnd,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsProvider).value ?? const <ProductView>[];
    return DetailPanel(
      title: event.name,
      subtitle: '${event.prices.length} menu',
      onClose: onClose,
      footer: PermissionGate(
        permission: Permission.manageProducts,
        child: Column(
          spacing: 12,
          children: [
            if (status == PriceEventStatus.active)
              PosButton.secondary(
                label: 'Kembalikan ke harga normal',
                size: PosButtonSize.md,
                expand: true,
                onPressed: onEnd,
              ),
            Row(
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
          ],
        ),
      ),
      children: [
        Row(
          children: [
            Text('Status', style: PosText.bodyMuted),
            const Spacer(),
            PriceEventBadge(status),
          ],
        ),
        SummaryRow('Mulai', _at(event.startAt)),
        SummaryRow('Berakhir', _endLabel(event)),
        const Divider(),
        Text('Harga event', style: PosText.heading),
        for (final p in products)
          if (event.prices[p.id] case final price?)
            SummaryRow(
              p.name,
              '${formatRupiah(price)} dari ${formatRupiah(p.price)}',
            ),
      ],
    );
  }
}
