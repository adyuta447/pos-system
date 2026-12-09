import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import 'event_harga_form.dart';

String _window(PriceEventRule e) {
  String at(DateTime d) => '${formatShortDate(d)} ${formatTime(d)}';
  return e.endAt == null
      ? '${at(e.startAt)}, sampai dikembalikan'
      : '${at(e.startAt)} s/d ${at(e.endAt!)}';
}

/// Produk → Event Harga: daftar event, tambah/ubah, dan kembalikan ke harga normal.
class EventHargaPage extends ConsumerWidget {
  const EventHargaPage({super.key});

  Future<void> _open(BuildContext context, [PriceEventRule? event]) =>
      showPosDialog<void>(
        context: context,
        builder: (_) => EventHargaForm(event: event),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events =
        ref.watch(priceEventsProvider).value ?? const <PriceEventRule>[];
    final repo = ref.read(priceEventRepositoryProvider);
    final now = ref.read(clockProvider)();
    final canEdit = ref
        .watch(permissionsProvider)
        .contains(Permission.manageProducts);
    return Scaffold(
      floatingActionButton: PosBreakpoints.isPhone(context) && canEdit
          ? PosFab(label: 'Buat event', onPressed: () => _open(context))
          : null,
      body: Column(
        children: [
          PageHeader(
            leading: IconButton(
              tooltip: 'Kembali ke Produk',
              icon: const Icon(LucideIcons.arrowLeft),
              color: PosColors.ink,
              onPressed: () => Navigator.pop(context),
            ),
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
                    onPressed: () => _open(context),
                  ),
                ),
            ],
          ),
          const Divider(),
          Expanded(
            child: events.isEmpty
                ? const EmptyState(
                    title: 'Belum ada event harga',
                    message: 'Ketuk Buat event untuk mengubah harga beberapa menu sekaligus.',
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: DataTableCard(
                      columns: const [
                        PosColumn('Event'),
                        PosColumn('Menu', width: 60, alignEnd: true),
                        PosColumn('Status', width: 90),
                        PosColumn('Aksi', width: 280, alignEnd: true),
                      ],
                      rowCount: events.length,
                      rowBuilder: (i) {
                        final e = events[i];
                        final active = isActiveAt(e, now);
                        final scheduled = now.isBefore(e.startAt);
                        return PosRow(
                          onTap: canEdit ? () => _open(context, e) : null,
                          cells: [
                            NameCell(e.name, caption: _window(e)),
                            NumText('${e.prices.length}'),
                            PosBadge(
                              active
                                  ? 'Aktif'
                                  : scheduled
                                  ? 'Terjadwal'
                                  : 'Selesai',
                              tone: active
                                  ? PosBadgeTone.success
                                  : scheduled
                                  ? PosBadgeTone.warning
                                  : PosBadgeTone.neutral,
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (active && canEdit)
                                  PosButton.secondary(
                                    label: 'Kembalikan ke harga normal',
                                    size: PosButtonSize.sm,
                                    onPressed: () => repo.endNow(e.id),
                                  ),
                                if (canEdit)
                                  IconButton(
                                    tooltip: 'Hapus',
                                    icon: Icon(
                                      LucideIcons.trash2,
                                      size: 18,
                                      color: PosColors.red,
                                    ),
                                    onPressed: () async {
                                      final ok = await showConfirm(
                                        context,
                                        title: 'Hapus ${e.name}?',
                                        message: 'Menu di event ini kembali ke harga normal.',
                                        confirmLabel: 'Hapus',
                                        danger: true,
                                      );
                                      if (ok) await repo.delete(e.id);
                                    },
                                  ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
