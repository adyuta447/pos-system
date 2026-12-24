import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/license/license.dart';
import '../../app/license/license_controller.dart';
import '../../app/providers.dart';
import '../../app/sync/sync_controller.dart';
import '../aktivasi/license_key_form.dart';
import 'settings_forms.dart';

const _maxRejectedRows = 5;

/// Tab Sync: kirim data ke server. Sengaja tanpa PermissionGate, data yang
/// sudah tercatat tetap harus bisa dikirim saat lisensi tidak aktif.
class SyncFields extends ConsumerStatefulWidget {
  const SyncFields({super.key});

  @override
  ConsumerState<SyncFields> createState() => _SyncFieldsState();
}

class _SyncFieldsState extends ConsumerState<SyncFields> {
  /// Form perpanjangan dibuka selagi lisensi masih aktif.
  var _renewing = false;

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(licenseProvider);
    if (!loaded.hasValue) return const SizedBox.shrink();
    final license = loaded.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Sync ke server'),
        if (license == null)
          LicenseKeyForm(onActivated: (_) {})
        else
          ..._status(license),
      ],
    );
  }

  List<Widget> _status(LicenseEntry license) {
    final sync = ref.watch(syncControllerProvider);
    final pending = ref.watch(pendingCountsProvider).value;
    final expires = DateTime.tryParse(license.expiresAt);
    final lastSync = license.lastSyncedAt?.toLocal();
    final status = ref.watch(licenseStatusProvider);
    // Saat 401 form sudah tampil di bawah pesan gagal.
    final needsKey = sync is SyncFailed && sync.needsKey;
    final red = PosText.body.copyWith(color: PosColors.red);
    return [
      Text(
        '${license.branchName} · ${license.umkmName}',
        style: PosText.body.copyWith(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      switch (status) {
        LicenseStatus.revoked => Text('Lisensi dicabut', style: red),
        LicenseStatus.active when expires != null => Text(
          'Lisensi berlaku sampai ${formatDate(expires)}',
          style: PosText.body,
        ),
        _ => Text('Lisensi habis', style: red),
      },
      Text(
        lastSync == null
            ? 'Belum pernah sync'
            : 'Sync terakhir: ${formatDate(lastSync)}, '
                  '${formatTime(lastSync)}',
        style: PosText.body,
      ),
      if (pending != null)
        Text(
          'Belum terkirim: ${pending.transactions} transaksi, '
          '${pending.expenses} pengeluaran',
          style: PosText.body,
        ),
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerRight,
        child: PosButton.primary(
          label: sync is SyncRunning
              ? 'Mengirim batch ${sync.batch} dari ${sync.totalBatches}…'
              : 'Sync sekarang',
          size: PosButtonSize.md,
          onPressed: sync is SyncRunning
              ? null
              : () => ref.read(syncControllerProvider.notifier).run(),
        ),
      ),
      ...switch (sync) {
        // Tidak diklaim lagi begitu ada data baru yang belum terkirim.
        SyncDone(rejected: []) => [
          const SizedBox(height: 16),
          Text(
            pending == (transactions: 0, expenses: 0)
                ? 'Semua data terkirim.'
                : 'Sync selesai',
            style: PosText.body,
          ),
        ],
        SyncDone(:final rejected) => [
          const SizedBox(height: 16),
          Text('${rejected.length} data ditolak server', style: red),
          for (final r in rejected.take(_maxRejectedRows))
            Text(
              [r.entity, r.code, ?r.message].join(' · '),
              style: PosText.bodyMuted,
            ),
        ],
        SyncFailed(:final message, :final needsKey) => [
          const SizedBox(height: 16),
          Text(message, style: red),
          if (needsKey) ...[
            const SizedBox(height: 16),
            LicenseKeyForm(
              // Server bisa mengembalikan token yang sama, jadi reset di sini juga.
              onActivated: (_) =>
                  ref.read(syncControllerProvider.notifier).reset(),
            ),
          ],
        ],
        SyncIdle() || SyncRunning() => const <Widget>[],
      },
      if (!needsKey && _renewing) ...[
        const SizedBox(height: 16),
        LicenseKeyForm(
          onActivated: (_) {
            ref.read(syncControllerProvider.notifier).reset();
            setState(() => _renewing = false);
          },
        ),
      ] else if (!needsKey && status == LicenseStatus.active) ...[
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: PosButton.secondary(
            label: 'Masukkan key baru',
            size: PosButtonSize.md,
            onPressed: () => setState(() => _renewing = true),
          ),
        ),
      ],
    ];
  }
}
