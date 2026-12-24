import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_kasir/app/license/license.dart';
import 'package:pos_kasir/app/license/license_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  LicenseEntry entry({
    String expiresAt = '2027-03-23',
    bool revoked = false,
    DateTime? lastSyncedAt,
  }) => LicenseEntry(
    syncToken: 'token-1',
    branchId: 'branch-1',
    branchName: 'Cabang Utama',
    umkmName: 'Warung Uji',
    deviceId: 'device-1',
    expiresAt: expiresAt,
    revoked: revoked,
    lastSyncedAt: lastSyncedAt,
  );

  // Harus paling atas: test lain menimpa isi mock.
  test('flutter_test_config installs an active license', () async {
    final stored = await SecureLicenseStore().read();
    expect(licenseStatus(stored, DateTime.now()), LicenseStatus.active);
  });

  test('active before expiresAt, expired on expiresAt (WIB)', () {
    expect(
      licenseStatus(entry(), DateTime.utc(2027, 3, 1)),
      LicenseStatus.active,
    );
    expect(
      licenseStatus(entry(), DateTime.utc(2027, 3, 23, 5)),
      LicenseStatus.expired,
    );
  });

  test('status flips at WIB midnight', () {
    expect(
      licenseStatus(entry(), DateTime.utc(2027, 3, 22, 16, 59)),
      LicenseStatus.active,
    );
    expect(
      licenseStatus(entry(), DateTime.utc(2027, 3, 22, 17)),
      LicenseStatus.expired,
    );
    // Sama untuk waktu lokal perangkat, apa pun zona waktunya.
    expect(
      licenseStatus(entry(), DateTime.utc(2027, 3, 22, 17).toLocal()),
      LicenseStatus.expired,
    );
  });

  test('revoked wins over date', () {
    expect(
      licenseStatus(
        entry(expiresAt: '2099-12-31', revoked: true),
        DateTime.utc(2027),
      ),
      LicenseStatus.revoked,
    );
  });

  test('malformed expiresAt fails closed', () async {
    for (final bad in [
      '23/03/2027',
      'invalid',
      'null',
      '2027-3-5',
      '2027-03-23T00:00:00Z',
    ]) {
      expect(
        licenseStatus(entry(expiresAt: bad), DateTime.utc(2027, 3, 1)),
        LicenseStatus.expired,
        reason: bad,
      );
      expect(
        licenseStatus(
          entry(expiresAt: bad, revoked: true),
          DateTime.utc(2027, 3, 1),
        ),
        LicenseStatus.revoked,
        reason: bad,
      );
      final json = entry(expiresAt: bad).toJson();
      expect(
        () => LicenseEntry.fromJson(json),
        throwsFormatException,
        reason: bad,
      );
      FlutterSecureStorage.setMockInitialValues({'license': jsonEncode(json)});
      expect(await SecureLicenseStore().read(), isNull, reason: bad);
    }
  });

  test('null entry is none', () {
    expect(licenseStatus(null, DateTime.utc(2027)), LicenseStatus.none);
  });

  test('entry round-trips through JSON', () {
    final original = entry(lastSyncedAt: DateTime.utc(2027, 1, 2, 3, 4, 5));
    final copy = LicenseEntry.fromJson(
      jsonDecode(jsonEncode(original.toJson())) as Map<String, Object?>,
    );
    expect(copy.toJson(), original.toJson());
    expect(copy.lastSyncedAt, original.lastSyncedAt);
    expect(
      LicenseEntry.fromJson(entry().toJson()).lastSyncedAt,
      isNull,
    );
  });

  test('copyWith keeps untouched fields', () {
    final changed = entry().copyWith(revoked: true);
    expect(changed.revoked, isTrue);
    expect(changed.toJson(), entry(revoked: true).toJson());
  });

  test('secure store writes then reads the entry', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = SecureLicenseStore();
    expect(await store.read(), isNull);
    await store.write(entry());
    expect((await store.read())?.toJson(), entry().toJson());
  });

  test('unreadable store yields none', () async {
    for (final broken in ['bukan json', '[]', '{"syncToken":1}']) {
      FlutterSecureStorage.setMockInitialValues({'license': broken});
      expect(await SecureLicenseStore().read(), isNull, reason: broken);
    }
  });

  test('memory store holds the last write', () async {
    final store = MemoryLicenseStore(testLicense(branchId: 'branch-9'));
    expect((await store.read())?.branchId, 'branch-9');
    await store.write(entry());
    expect((await store.read())?.toJson(), entry().toJson());
  });
}
