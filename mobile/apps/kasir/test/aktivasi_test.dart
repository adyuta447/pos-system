import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_kasir/features/kasir/kasir_page.dart';
import 'package:pos_ui/pos_ui.dart';
import 'package:pos_kasir/app/api/pos_api.dart';
import 'package:pos_kasir/app/license/license.dart';
import 'package:pos_kasir/app/license/license_controller.dart';
import 'package:pos_kasir/app/license/license_store.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/app/router.dart';
import 'package:pos_kasir/main.dart';

import 'helpers.dart';

/// Penyimpanan yang belum menjawab sampai [answer] diselesaikan.
class _SlowStore extends MemoryLicenseStore {
  final answer = Completer<LicenseEntry?>();

  @override
  Future<LicenseEntry?> read() => answer.future;
}

MockClient _verified({
  String branchId = 'branch-1',
  String expiresAt = '2099-01-31',
}) => MockClient(
  (_) async => http.Response(
    jsonEncode({
      'data': {
        'branch_id': branchId,
        'branch_name': 'Cabang Tebet',
        'umkm_name': 'Warung Bu Sri',
        'expires_at': expiresAt,
        'sync_token': 'new-token',
      },
    }),
    200,
  ),
);

ProviderContainer _container(MemoryLicenseStore store, http.Client client) {
  final c = ProviderContainer(
    overrides: [
      licenseStoreProvider.overrideWithValue(store),
      posApiProvider.overrideWithValue(PosApi(client, baseUrl: 'http://test')),
    ],
  );
  addTearDown(c.dispose);
  c.listen(licenseProvider, (_, _) {});
  return c;
}

Future<PosDatabase> _launch(
  WidgetTester t,
  http.Client client, {
  Size size = const Size(1000, 576),
  LicenseStore? store,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = PosDatabase(NativeDatabase.memory());
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        licenseStoreProvider.overrideWithValue(store ?? MemoryLicenseStore()),
        posApiProvider.overrideWithValue(
          PosApi(client, baseUrl: 'http://test'),
        ),
      ],
      child: const KasirApp(splashMinimum: Duration.zero),
    ),
  );
  await settle(t);
  return db;
}

Future<void> _close(WidgetTester t, PosDatabase db) async {
  await t.pumpWidget(const SizedBox());
  unawaited(db.close());
  await t.pump(const Duration(seconds: 1));
}

Future<void> _verify(WidgetTester t, String key) async {
  await t.enterText(find.widgetWithText(TextField, 'License key'), key);
  await t.pump();
  await tapAndSettle(t, find.text('Verifikasi'));
}

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await loadInter();
  });

  testWidgets('fresh install opens Aktivasi lisensi before Setup awal', (
    t,
  ) async {
    final db = await _launch(t, _verified());
    expect(find.text('Aktivasi lisensi'), findsOneWidget);
    expect(find.text('Masukkan license key dari owner'), findsOneWidget);
    expect(find.text('Setup awal'), findsNothing);
    expect(t.takeException(), isNull);
    await _close(t, db);
  });

  testWidgets('splash stays until the license is read, never the register', (
    t,
  ) async {
    final store = _SlowStore();
    final db = await _launch(t, _verified(), store: store);
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(KasirPage), findsNothing);

    store.answer.complete(null);
    await settle(t);
    expect(find.text('Aktivasi lisensi'), findsOneWidget);
    expect(find.byType(KasirPage), findsNothing);
    await _close(t, db);
  });

  testWidgets('button says Memverifikasi… while waiting for the server', (
    t,
  ) async {
    final reply = Completer<http.Response>();
    final db = await _launch(t, MockClient((_) => reply.future));
    await _verify(t, 'POS1.a.b');
    expect(find.text('Memverifikasi…'), findsOneWidget);
    expect(find.text('Verifikasi'), findsNothing);

    reply.complete(http.Response('{"code":"LICENSE_INVALID"}', 422));
    await settle(t);
    expect(find.text('Verifikasi'), findsOneWidget);
    await _close(t, db);
  });

  test('activate rejects a malformed expires_at and saves nothing', () async {
    final store = MemoryLicenseStore();
    final c = _container(store, _verified(expiresAt: '31/01/2099'));
    await expectLater(
      c.read(licenseProvider.notifier).activate('POS1.a.b'),
      throwsA(isA<ServerFailure>()),
    );
    expect(await store.read(), isNull);
    expect(c.read(licenseProvider).value, isNull);
  });

  for (final size in const [Size(1000, 576), Size(360, 640)]) {
    testWidgets('valid key shows branch, then continues to Setup awal with '
        'store name prefilled at $size', (t) async {
      final db = await _launch(t, _verified(), size: size);
      await _verify(t, 'POS1.a.b');

      expect(find.text('Warung Bu Sri'), findsOneWidget);
      expect(find.text('Cabang Tebet'), findsOneWidget);
      expect(find.text('Berlaku sampai 31 Jan 2099'), findsOneWidget);
      expect(find.text('Setup awal'), findsNothing);
      expect(t.takeException(), isNull);

      await tapAndSettle(t, find.text('Lanjut ke setup'));
      expect(find.text('Setup awal'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Warung Bu Sri'),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
      await _close(t, db);
    });
  }

  testWidgets('invalid key shows the server reason and stays on the page', (
    t,
  ) async {
    final db = await _launch(
      t,
      MockClient((_) async => http.Response('{"code":"LICENSE_INVALID"}', 422)),
    );
    await _verify(t, 'salah');
    expect(
      find.text('License key tidak valid. Cek lagi key dari owner.'),
      findsOneWidget,
    );
    expect(find.text('Aktivasi lisensi'), findsOneWidget);
    await _close(t, db);
  });

  testWidgets('no internet shows the connection message', (t) async {
    final db = await _launch(
      t,
      MockClient((_) async => throw http.ClientException('offline')),
      size: const Size(360, 640),
    );
    await _verify(t, 'POS1.a.b');
    expect(
      find.textContaining('Tidak bisa terhubung ke server.'),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
    await _close(t, db);
  });

  testWidgets('unexpected error shows a generic message and allows retry', (
    t,
  ) async {
    var calls = 0;
    final db = await _launch(
      t,
      MockClient((_) async {
        calls++;
        throw ArgumentError('bad url');
      }),
    );
    await _verify(t, 'POS1.a.b');
    expect(find.text('Aktivasi gagal. Coba lagi.'), findsOneWidget);
    await tapAndSettle(t, find.text('Verifikasi'));
    expect(calls, 2);
    await _close(t, db);
  });

  test(
    'activate rejects a key for another branch and keeps the old entry',
    () async {
      final store = MemoryLicenseStore(testLicense());
      final c = _container(store, _verified(branchId: 'branch-2'));
      await expectLater(
        c.read(licenseProvider.notifier).activate('POS1.a.b'),
        throwsA(isA<BranchMismatch>()),
      );
      expect((await store.read())!.syncToken, 'test-token');
      expect(c.read(licenseProvider).value!.syncToken, 'test-token');
    },
  );

  test('activate keeps deviceId and lastSyncedAt from the old entry', () async {
    final synced = DateTime.utc(2026, 12, 1, 3);
    final store = MemoryLicenseStore(
      testLicense().copyWith(revoked: true, lastSyncedAt: synced),
    );
    final c = _container(store, _verified());
    final entry = await c.read(licenseProvider.notifier).activate('POS1.a.b');
    expect(entry.deviceId, 'test-device');
    expect(entry.lastSyncedAt, synced);
    expect(entry.syncToken, 'new-token');
    expect(entry.revoked, isFalse);
    expect((await store.read())!.toJson(), entry.toJson());
  });

  test(
    'first activation creates a deviceId; markRevoked and recordSync save',
    () async {
      final store = MemoryLicenseStore();
      final c = _container(store, _verified());
      final controller = c.read(licenseProvider.notifier);
      final entry = await controller.activate('POS1.a.b');
      expect(entry.deviceId, isNotEmpty);
      expect(c.read(licenseStatusProvider), LicenseStatus.active);

      final at = DateTime.utc(2026, 12, 2);
      await controller.recordSync(at);
      await controller.markRevoked();
      final saved = (await store.read())!;
      expect(saved.lastSyncedAt, at);
      expect(saved.revoked, isTrue);
      expect(c.read(licenseStatusProvider), LicenseStatus.revoked);
    },
  );

  test('redirect rules', () {
    String? go(
      String location, {
      bool demo = false,
      bool? setupDone = false,
      LicenseStatus? status = LicenseStatus.none,
      bool confirming = false,
    }) => appRedirect(
      demo: demo,
      setupDone: setupDone,
      status: status,
      location: location,
      confirming: confirming,
    );
    const active = LicenseStatus.active;

    expect(go('/kasir', setupDone: null), isNull);
    expect(go('/kasir', status: null), isNull);
    expect(go('/kasir'), '/aktivasi');
    expect(go('/setup'), '/aktivasi');
    expect(go('/aktivasi'), isNull);
    expect(go('/aktivasi', status: active), '/setup');
    expect(go('/aktivasi', status: active, confirming: true), isNull);
    expect(go('/aktivasi', status: active, setupDone: true), '/kasir');
    expect(go('/kasir', status: active), '/setup');
    expect(go('/setup', status: active, setupDone: true), '/kasir');
    expect(go('/kasir', setupDone: true), isNull);
    // Build demo tidak pernah diminta aktivasi.
    expect(go('/kasir', demo: true), '/setup');
    expect(go('/kasir', demo: true, setupDone: true, status: active), isNull);
  });
}
