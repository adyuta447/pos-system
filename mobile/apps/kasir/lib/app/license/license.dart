enum LicenseStatus { none, active, expired, revoked }

final _dateShape = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Bentuk YYYY-MM-DD, syarat `expiresAt`.
bool isLicenseDate(String s) => _dateShape.hasMatch(s);

/// Lisensi perangkat ini beserta token sync-nya.
class LicenseEntry {
  const LicenseEntry({
    required this.syncToken,
    required this.branchId,
    required this.branchName,
    required this.umkmName,
    required this.deviceId,
    required this.expiresAt,
    this.revoked = false,
    this.lastSyncedAt,
  });

  factory LicenseEntry.fromJson(Map<String, Object?> j) => LicenseEntry(
    syncToken: j['syncToken'] as String,
    branchId: j['branchId'] as String,
    branchName: j['branchName'] as String,
    umkmName: j['umkmName'] as String,
    deviceId: j['deviceId'] as String,
    expiresAt: _date(j['expiresAt'] as String),
    revoked: j['revoked'] as bool,
    lastSyncedAt: switch (j['lastSyncedAt']) {
      final String s => DateTime.parse(s),
      _ => null,
    },
  );

  static String _date(String s) => _dateShape.hasMatch(s)
      ? s
      : throw FormatException('expiresAt bukan YYYY-MM-DD', s);

  final String syncToken, branchId, branchName, umkmName, deviceId;

  /// 'YYYY-MM-DD', tanggal WIB pertama saat lisensi sudah tidak berlaku.
  final String expiresAt;
  final bool revoked;
  final DateTime? lastSyncedAt;

  Map<String, Object?> toJson() => {
    'syncToken': syncToken,
    'branchId': branchId,
    'branchName': branchName,
    'umkmName': umkmName,
    'deviceId': deviceId,
    'expiresAt': expiresAt,
    'revoked': revoked,
    'lastSyncedAt': lastSyncedAt?.toIso8601String(),
  };

  LicenseEntry copyWith({
    String? syncToken,
    String? branchId,
    String? branchName,
    String? umkmName,
    String? deviceId,
    String? expiresAt,
    bool? revoked,
    DateTime? lastSyncedAt,
  }) => LicenseEntry(
    syncToken: syncToken ?? this.syncToken,
    branchId: branchId ?? this.branchId,
    branchName: branchName ?? this.branchName,
    umkmName: umkmName ?? this.umkmName,
    deviceId: deviceId ?? this.deviceId,
    expiresAt: expiresAt ?? this.expiresAt,
    revoked: revoked ?? this.revoked,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
  );
}

/// Hari ini (WIB) < expiresAt → active. revoked menang atas tanggal.
/// null → none. expiresAt yang bukan YYYY-MM-DD → expired.
LicenseStatus licenseStatus(LicenseEntry? entry, DateTime now) {
  if (entry == null) return LicenseStatus.none;
  if (entry.revoked) return LicenseStatus.revoked;
  final wib = now.toUtc().add(const Duration(hours: 7));
  final today = wib.toIso8601String().substring(0, 10);
  return _dateShape.hasMatch(entry.expiresAt) &&
          today.compareTo(entry.expiresAt) < 0
      ? LicenseStatus.active
      : LicenseStatus.expired;
}

/// Sisa waktu sampai tengah malam WIB berikutnya, saat status bisa berubah.
/// Dilebihkan sedetik supaya timer yang terlalu cepat tidak jatuh di hari lama.
Duration untilNextWibMidnight(DateTime now) {
  final wib = now.toUtc().add(const Duration(hours: 7));
  return DateTime.utc(wib.year, wib.month, wib.day + 1).difference(wib) +
      const Duration(seconds: 1);
}

/// Lisensi aktif untuk test.
LicenseEntry testLicense({String branchId = 'branch-1'}) => LicenseEntry(
  syncToken: 'test-token',
  branchId: branchId,
  branchName: 'Cabang Uji',
  umkmName: 'UMKM Uji',
  deviceId: 'test-device',
  expiresAt: '2099-12-31',
);
