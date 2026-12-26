import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import 'format.dart';
import 'providers.dart';

/// Tombol notifikasi di ujung kanan top bar semua halaman (lewat [PageHeaderScope]).
/// Isinya: yang perlu diperhatikan (dari laporan BEP bulan berjalan) dan semua aktivitas
/// tambah/ubah/hapus. Ketuk satu baris = langsung ke bagian terkait.
class AppNotificationBell extends ConsumerWidget {
  const AppNotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = DateTime(DateTime.now().year, DateTime.now().month);
    final report = ref
        .watch(bepReportProvider((start: start, end: periodEndFrom(start))))
        .value;
    final activity = ref.watch(activityProvider).value ?? const [];
    return NotificationBell(
      // Hanya 5 teratas supaya tidak menumpuk; yang perlu perhatian di depan.
      items: [
        if (report != null) ..._attention(context, ref, report),
        for (final a in activity) _activity(context, ref, a),
      ].take(_maxItems).toList(),
      onOpened: ref.read(activityRepositoryProvider).markAllSeen,
      // Yang perlu perhatian hilang sendiri saat sudah ditangani; yang dibersihkan = aktivitas.
      onClear: activity.isEmpty
          ? null
          : ref.read(activityRepositoryProvider).clearAll,
    );
  }
}

const _maxItems = 5;

List<PosNotification> _attention(
  BuildContext context,
  WidgetRef ref,
  BepReport r,
) {
  final notSet = [
    for (final p in r.products)
      if (p.hppMissing) p,
  ];
  // Ketukannya menulis ulang modal di penjualan lama, jadi terkunci saat lisensi tidak aktif.
  final canWrite = ref
      .watch(permissionsProvider)
      .contains(Permission.writeData);
  final soldBefore = [
    for (final p in r.products)
      if (canWrite && !p.hppMissing && p.qtyWithoutHpp > 0) p,
  ];
  return [
    if (notSet.isNotEmpty)
      PosNotification(
        title: '${notSet.length} produk belum ada modal',
        message: notSet.map((p) => p.name).join(', '),
        urgent: true,
        // Langsung ke produk pertama yang HPP-nya belum diatur.
        onTap: () => _open(
          context,
          ref,
          ActivityEntity.product,
          productId: notSet.first.productId,
        ),
      ),
    if (soldBefore.isNotEmpty)
      PosNotification(
        title: '${soldBefore.length} produk laku sebelum ada modal',
        message:
            'Penjualan ${formatRupiah(soldBefore.fold(0, (s, p) => s + p.salesWithoutHpp))} '
            'belum masuk hitungan BEP dan untung bersih. Ketuk untuk pakai modal sekarang.',
        urgent: true,
        onTap: () => _applyHpp(context, ref),
      ),
    if (r.fixedCost == 0)
      PosNotification(
        title: 'Biaya bulanan masih Rp0',
        message:
            'BEP belum bisa dihitung. Catat sewa, gaji, internet, atau listrik di menu Biaya '
            'sebagai Biaya Bulanan.',
        urgent: true,
        onTap: () => _open(context, ref, ActivityEntity.expense),
      ),
  ];
}

PosNotification _activity(
  BuildContext context,
  WidgetRef ref,
  ActivityView a,
) => PosNotification(
  title: '${a.entity.label} ${a.action.label}',
  message: a.title,
  time: _time(a.at),
  unread: !a.seen,
  onTap: () => _open(
    context,
    ref,
    a.entity,
    productId:
        a.entity == ActivityEntity.product && a.action != ActivityAction.deleted
        ? a.entityId
        : null,
  ),
);

/// Pindah ke halaman data itu; produk langsung terpilih.
void _open(
  BuildContext context,
  WidgetRef ref,
  ActivityEntity entity, {
  String? productId,
}) {
  if (productId != null) ref.read(focusProductProvider.notifier).set(productId);
  context.go(switch (entity) {
    ActivityEntity.product ||
    ActivityEntity.category ||
    ActivityEntity.subcategory ||
    ActivityEntity.priceEvent => '/produk',
    ActivityEntity.consumable => '/bahan',
    ActivityEntity.expense => '/pengeluaran',
    ActivityEntity.sale => '/riwayat',
    ActivityEntity.settings => '/pengaturan',
  });
}

String _time(DateTime t) {
  final hm = formatTime(t);
  return dateOnly(t) == dateOnly(DateTime.now())
      ? 'Hari ini $hm'
      : '${t.day}/${t.month} $hm';
}

Future<void> _applyHpp(BuildContext context, WidgetRef ref) async {
  final ok = await showPosDialog<bool>(
    context: context,
    builder: (d) => PosFormDialog(
      title: 'Pakai modal sekarang?',
      body: Text(
        'Penjualan sebelum modal diatur bakal pakai modal yang sekarang, jadi ikut masuk '
        'BEP dan untung bersih. Penjualan yang sudah ada modal-nya tetap aman.',
        style: PosText.bodyMuted.copyWith(height: 1.5),
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.pop(d, false),
        ),
        PosButton.primary(
          label: 'Pakai modal sekarang',
          size: PosButtonSize.md,
          onPressed: () => Navigator.pop(d, true),
        ),
      ],
    ),
  );
  if (ok != true) return;
  final n = await ref
      .read(bepRepositoryProvider)
      .applyCurrentHppToUnsnapshotted();
  if (context.mounted) {
    await showNotice(
      context,
      title: 'Modal sudah dipakai',
      message: '$n item penjualan sekarang sudah pakai modal.',
    );
  }
}
