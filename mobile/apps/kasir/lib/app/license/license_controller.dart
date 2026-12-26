import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_data/pos_data.dart';

import '../api/pos_api.dart';
import '../demo_boot.dart';
import '../providers.dart';
import 'license.dart';
import 'license_store.dart';

final licenseStoreProvider = Provider<LicenseStore>(
  (_) => SecureLicenseStore(),
);

/// Key sah tetapi milik cabang lain dari lisensi yang sudah tersimpan.
final class BranchMismatch implements Exception {
  const BranchMismatch();

  String get message => 'Key ini untuk cabang lain.';
}

class LicenseController extends AsyncNotifier<LicenseEntry?> {
  @override
  Future<LicenseEntry?> build() => ref.watch(licenseStoreProvider).read();

  /// Verifikasi online lalu simpan. Melempar ApiFailure atau BranchMismatch;
  /// tidak menyimpan apa pun saat gagal. deviceId lama dipakai ulang;
  /// lastSyncedAt dipertahankan.
  Future<LicenseEntry> activate(String key) async {
    await future;
    final verified = await ref.read(posApiProvider).verifyLicense(key);
    // Sebelum disimpan: tanggal rusak membuat konfirmasi aktivasi macet.
    if (!isLicenseDate(verified.expiresAt)) throw const ServerFailure();
    return _serialized(() async {
      // Dibaca setelah panggilan server: sync bisa mengubahnya selagi menunggu.
      final old = state.value;
      if (old != null && old.branchId != verified.branchId) {
        throw const BranchMismatch();
      }
      final entry = LicenseEntry(
        syncToken: verified.syncToken,
        branchId: verified.branchId,
        branchName: verified.branchName,
        umkmName: verified.umkmName,
        deviceId: old?.deviceId ?? newId(),
        expiresAt: verified.expiresAt,
        lastSyncedAt: old?.lastSyncedAt,
      );
      await _save(entry);
      return entry;
    });
  }

  /// [ifToken]: hanya cabut bila lisensi tersimpan masih memakai token itu.
  Future<void> markRevoked({String? ifToken}) => _update(
    (e) => ifToken == null || e.syncToken == ifToken
        ? e.copyWith(revoked: true)
        : e,
  );

  Future<void> recordSync(DateTime syncedAt) =>
      _update((e) => e.copyWith(lastSyncedAt: syncedAt));

  Future<void> _update(LicenseEntry Function(LicenseEntry) change) async {
    await future;
    await _serialized(() async {
      final entry = state.value;
      if (entry != null) await _save(change(entry));
    });
  }

  Future<void> _writes = Future.value();

  /// Baca lalu tulis satu per satu: tanpa antrean, perubahan yang berangkat dari
  /// entry lama bisa menimpa lisensi yang sedang disimpan.
  Future<T> _serialized<T>(Future<T> Function() action) {
    final done = _writes.then((_) => action());
    _writes = done.then<void>((_) {}, onError: (_) {});
    return done;
  }

  Future<void> _save(LicenseEntry entry) async {
    await ref.read(licenseStoreProvider).write(entry);
    state = AsyncData(entry);
  }
}

final licenseProvider = AsyncNotifierProvider<LicenseController, LicenseEntry?>(
  LicenseController.new,
);

/// null selama licenseProvider memuat. Build demo → selalu active.
final licenseStatusProvider = Provider<LicenseStatus?>((ref) {
  if (isDemoBuild) return LicenseStatus.active;
  final license = ref.watch(licenseProvider);
  if (!license.hasValue) return null;
  return licenseStatus(license.value, ref.watch(clockProvider)());
});

/// Halaman aktivasi masih menampilkan konfirmasi: router belum boleh
/// memindahkannya walau lisensi sudah aktif.
class ActivationFlow {
  var confirming = false;
}

final activationFlowProvider = Provider((_) => ActivationFlow());
