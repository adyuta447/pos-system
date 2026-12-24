import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/pos_api.dart';
import '../license/license_controller.dart';
import '../providers.dart';

const _transactionsPerBatch = 200;
const _expensesPerBatch = 500;

sealed class SyncState {
  const SyncState();
}

final class SyncIdle extends SyncState {
  const SyncIdle();
}

final class SyncRunning extends SyncState {
  const SyncRunning(this.batch, this.totalBatches);

  final int batch, totalBatches;
}

final class SyncDone extends SyncState {
  const SyncDone({required this.sent, required this.rejected});

  /// Jumlah data yang diterima server, termasuk kategori dan produk.
  final int sent;
  final List<SyncRejection> rejected;
}

final class SyncFailed extends SyncState {
  const SyncFailed(this.message, {this.needsKey = false});

  final String message;

  /// Token ditolak (401): hanya license key baru yang menolong.
  final bool needsKey;
}

/// Tidak autoDispose: keluar dari Pengaturan tidak boleh memutus sync, apalagi
/// membuat yang kedua.
class SyncController extends Notifier<SyncState> {
  @override
  SyncState build() {
    // Hasil lama milik token lama, mis. "dicabut" setelah key baru diaktifkan.
    ref.listen(
      licenseProvider.select((l) => l.value?.syncToken),
      (_, _) => reset(),
    );
    return const SyncIdle();
  }

  /// Lupakan hasil terakhir. Tidak menyentuh sync yang sedang berjalan.
  void reset() {
    if (state is! SyncRunning) state = const SyncIdle();
  }

  /// Tidak melakukan apa pun bila sudah berjalan.
  Future<void> run() async {
    if (state is SyncRunning) return;
    // Sebelum await pertama, supaya panggilan kedua langsung tertahan.
    state = const SyncRunning(1, 1);
    try {
      _emit(await _push());
    } catch (_) {
      // Database, data rusak, atau bug: jangan sampai tertahan di SyncRunning.
      _emit(const SyncFailed('Sync gagal. Coba lagi.'));
    }
  }

  /// Container bisa sudah dibuang selagi menunggu.
  void _emit(SyncState next) {
    if (ref.mounted) state = next;
  }

  /// Gagal menulis lisensi tidak boleh mengubah hasil sync atau menelan pesannya.
  Future<void> _updateLicense(
    Future<void> Function(LicenseController license) change,
  ) async {
    try {
      await change(ref.read(licenseProvider.notifier));
    } catch (_) {}
  }

  Future<SyncState> _push() async {
    final license = await ref.read(licenseProvider.future);
    if (license == null) {
      return const SyncFailed('Belum ada lisensi. Masukkan license key dulu.');
    }
    final repo = ref.read(syncRepositoryProvider);
    final api = ref.read(posApiProvider);

    try {
      final pending = await repo.watchPendingCounts().first;
      var total =
          1 +
          max<int>(
            (pending.transactions / _transactionsPerBatch).ceil(),
            (pending.expenses / _expensesPerBatch).ceil(),
          );
      var batch = 1;
      _emit(SyncRunning(batch, total));

      final catalog = await repo.readCatalog();
      var response = await api.pushSync(license.syncToken, {
        'device_id': license.deviceId,
        'settings': catalog.settings,
        'categories': catalog.categories,
        // Daftar kosong berarti "hapus semua produk cabang" di server. Produk
        // terhapus tetap punya baris, jadi kosong = tablet belum pernah punya.
        if (catalog.products.isNotEmpty) 'products': catalog.products,
      });
      await _updateLicense((l) => l.recordSync(response.syncedAt));
      var sent = _accepted(response);
      final rejected = [...response.rejected];

      // Semua yang sudah dikirim dilewati, bukan hanya yang ditolak: baris yang
      // diubah di detik jam baca tidak ditandai dan akan terbaca lagi terus.
      final sentTransactions = <String>{};
      final sentExpenses = <String>{};
      var maxTransactions = _transactionsPerBatch;
      var maxExpenses = _expensesPerBatch;
      while (true) {
        final page = await repo.readPendingPage(
          skipTransactionIds: sentTransactions,
          skipExpenseIds: sentExpenses,
          maxTransactions: maxTransactions,
          maxExpenses: maxExpenses,
        );
        if (page.isEmpty) break;
        batch++;
        total = max(total, batch);
        _emit(SyncRunning(batch, total));

        try {
          response = await api.pushSync(license.syncToken, {
            'device_id': license.deviceId,
            'transactions': [for (final t in page.transactions) t.json],
            'expenses': [for (final e in page.expenses) e.json],
          });
        } on PayloadTooLarge {
          final transactions = page.transactions.length;
          final expenses = page.expenses.length;
          if (transactions <= 1 && expenses <= 1) rethrow;
          if (transactions > 1) maxTransactions = transactions ~/ 2;
          if (expenses > 1) maxExpenses = expenses ~/ 2;
          batch--;
          continue;
        }

        await _updateLicense((l) => l.recordSync(response.syncedAt));
        await repo.markSynced(
          page,
          rejectedTransactionIds: _ids(response, 'transactions'),
          rejectedExpenseIds: _ids(response, 'expenses'),
        );
        sentTransactions.addAll(page.transactions.map((t) => t.id));
        sentExpenses.addAll(page.expenses.map((e) => e.id));
        sent += _accepted(response);
        rejected.addAll(response.rejected);
      }

      return SyncDone(sent: sent, rejected: rejected);
    } on LicenseRevoked catch (failure) {
      // Lisensi baru yang diaktifkan selagi sync berjalan tidak ikut dicabut.
      await _updateLicense((l) => l.markRevoked(ifToken: license.syncToken));
      return SyncFailed(failure.message);
    } on ApiFailure catch (failure) {
      final left = await repo.watchPendingCounts().first;
      return SyncFailed(
        'Sync terhenti, ${left.transactions + left.expenses} data belum '
        'terkirim. ${failure.message}',
        needsKey: failure is Unauthorized,
      );
    }
  }

  static int _accepted(SyncResponse response) =>
      response.accepted.values.fold(0, (sum, n) => sum + n);

  static Set<String> _ids(SyncResponse response, String entity) => {
    for (final r in response.rejected)
      if (r.entity == entity) r.id,
  };
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
