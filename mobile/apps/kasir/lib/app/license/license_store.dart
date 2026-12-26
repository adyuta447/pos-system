import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'license.dart';

abstract interface class LicenseStore {
  /// Gagal baca atau parse → null, tidak melempar.
  Future<LicenseEntry?> read();
  Future<void> write(LicenseEntry entry);
}

/// Lisensi sebagai JSON di penyimpanan terenkripsi perangkat.
class SecureLicenseStore implements LicenseStore {
  static const _key = 'license';
  static const _storage = FlutterSecureStorage();

  @override
  Future<LicenseEntry?> read() async {
    try {
      // Keystore di sebagian tablet (mis. Huawei) bisa tidak pernah membalas; tanpa batas
      // waktu splash menunggu selamanya. Habis waktu = dianggap belum ada lisensi.
      final raw = await _storage
          .read(key: _key)
          .timeout(const Duration(seconds: 5));
      if (raw == null) return null;
      return LicenseEntry.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } catch (_) {
      // Termasuk TypeError dari JSON yang bentuknya salah.
      return null;
    }
  }

  @override
  Future<void> write(LicenseEntry entry) =>
      _storage.write(key: _key, value: jsonEncode(entry.toJson()));
}

class MemoryLicenseStore implements LicenseStore {
  MemoryLicenseStore([this._entry]);

  LicenseEntry? _entry;

  @override
  Future<LicenseEntry?> read() async => _entry;

  @override
  Future<void> write(LicenseEntry entry) async => _entry = entry;
}
