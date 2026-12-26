import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_kasir/app/api/pos_api.dart';
import 'package:pos_kasir/app/format.dart';
import 'package:pos_kasir/app/license/license.dart';
import 'package:pos_kasir/app/license/license_controller.dart';
import 'package:pos_kasir/app/license/license_store.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/app/router.dart';
import 'package:pos_kasir/app/sync/sync_controller.dart';
import 'package:pos_kasir/features/aktivasi/license_key_form.dart';
import 'package:pos_kasir/features/pengaturan/sync_fields.dart';
import 'package:pos_kasir/main.dart';
import 'package:pos_ui/pos_ui.dart';

import 'helpers.dart';

/// State sync yang ditentukan tes; run() hanya dihitung.
class _FakeSync extends SyncController {
  _FakeSync(this.initial);

  final SyncState initial;
  var runs = 0;

  @override
  SyncState build() => initial;

  @override
  Future<void> run() async => runs++;
}

Future<_FakeSync> _pump(
  WidgetTester t, {
  LicenseEntry? license,
  bool licensed = true,
  SyncState state = const SyncIdle(),
  PendingCounts pending = (transactions: 12, expenses: 3),
  http.Client? server,
}) async {
  final sync = _FakeSync(state);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        licenseStoreProvider.overrideWithValue(
          MemoryLicenseStore(licensed ? license ?? testLicense() : null),
        ),
        pendingCountsProvider.overrideWithValue(AsyncData(pending)),
        syncControllerProvider.overrideWith(() => sync),
        if (server != null)
          posApiProvider.overrideWithValue(
            PosApi(server, baseUrl: 'http://test'),
          ),
      ],
      child: MaterialApp(
        theme: posTheme(),
        home: const Scaffold(body: SingleChildScrollView(child: SyncFields())),
      ),
    ),
  );
  await t.pump();
  return sync;
}

/// Tombol sync selalu tombol pertama di tab.
PosButton _button(WidgetTester t) =>
    t.widget<PosButton>(find.byType(PosButton).first);

const _renew = 'Masukkan key baru';

http.Response _verified(String branchId) => http.Response(
  jsonEncode({
    'data': {
      'branch_id': branchId,
      'branch_name': 'Cabang Uji',
      'umkm_name': 'UMKM Uji',
      'expires_at': '2100-01-31',
      'sync_token': 'renewed-token',
    },
  }),
  200,
);

LicenseEntry? _stored(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(SyncFields)))
        .read(licenseProvider)
        .value;

Future<void> _submitKey(WidgetTester t) async {
  await t.enterText(find.byType(TextField), 'POS1.a.b');
  await t.pump();
  await tapAndSettle(t, find.text('Verifikasi'));
}

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await loadInter();
  });

  testWidgets('shows branch, license date, last sync and pending counts', (
    t,
  ) async {
    final syncedAt = DateTime.utc(2026, 12, 24, 7, 5);
    await _pump(t, license: testLicense().copyWith(lastSyncedAt: syncedAt));

    final local = syncedAt.toLocal();
    expect(find.text('Cabang Uji · UMKM Uji'), findsOneWidget);
    expect(
      find.text('Lisensi berlaku sampai ${formatDate(DateTime(2099, 12, 31))}'),
      findsOneWidget,
    );
    expect(
      find.text('Sync terakhir: ${formatDate(local)}, ${formatTime(local)}'),
      findsOneWidget,
    );
    expect(
      find.text('Belum terkirim: 12 transaksi, 3 pengeluaran'),
      findsOneWidget,
    );
  });

  testWidgets('says when the tablet has never synced', (t) async {
    await _pump(t);
    expect(find.text('Belum pernah sync'), findsOneWidget);
  });

  testWidgets('shows expired or revoked instead of the license date', (
    t,
  ) async {
    for (final (license, label) in [
      (testLicense().copyWith(expiresAt: '2020-01-01'), 'Lisensi habis'),
      (testLicense().copyWith(revoked: true), 'Lisensi dicabut'),
    ]) {
      await t.pumpWidget(const SizedBox());
      await _pump(t, license: license);
      expect(find.text(label), findsOneWidget);
      expect(find.text(_renew), findsNothing);
      expect(find.textContaining('berlaku sampai'), findsNothing);
      expect(_button(t).onPressed, isNotNull);
    }
  });

  testWidgets('button starts a sync', (t) async {
    final sync = await _pump(t);
    await tapAndSettle(t, find.text('Sync sekarang'));
    expect(sync.runs, 1);
  });

  testWidgets('button is disabled while syncing', (t) async {
    await _pump(t, state: const SyncRunning(2, 4));
    expect(_button(t).label, 'Mengirim batch 2 dari 4…');
    expect(_button(t).onPressed, isNull);
  });

  testWidgets('says all data is sent after a full sync', (t) async {
    await _pump(
      t,
      state: const SyncDone(sent: 3, rejected: []),
      pending: (transactions: 0, expenses: 0),
    );
    expect(find.text('Semua data terkirim.'), findsOneWidget);
  });

  testWidgets('drops the success line once something is pending again', (
    t,
  ) async {
    for (final pending in [
      (transactions: 1, expenses: 0),
      (transactions: 0, expenses: 1),
    ]) {
      await t.pumpWidget(const SizedBox());
      await _pump(
        t,
        state: const SyncDone(sent: 3, rejected: []),
        pending: pending,
      );
      expect(find.text('Semua data terkirim.'), findsNothing);
      expect(find.text('Sync selesai'), findsOneWidget);
      expect(find.textContaining('ditolak server'), findsNothing);
    }
  });

  testWidgets('an active license can be renewed before it expires', (t) async {
    await _pump(t, server: MockClient((_) async => _verified('branch-1')));
    expect(find.byType(LicenseKeyForm), findsNothing);

    await tapAndSettle(t, find.text(_renew));
    expect(find.byType(LicenseKeyForm), findsOneWidget);

    await _submitKey(t);
    expect(_stored(t)!.syncToken, 'renewed-token');
    expect(_stored(t)!.expiresAt, '2100-01-31');
    expect(find.byType(LicenseKeyForm), findsNothing);
    expect(find.text(_renew), findsOneWidget);
  });

  testWidgets('a wrong or other-branch key keeps the current license', (
    t,
  ) async {
    for (final (response, error) in [
      (
        http.Response(jsonEncode({'code': 'LICENSE_INVALID'}), 422),
        const LicenseInvalid().message,
      ),
      (_verified('branch-2'), const BranchMismatch().message),
    ]) {
      await t.pumpWidget(const SizedBox());
      await _pump(t, server: MockClient((_) async => response));
      final before = _stored(t)!;

      await tapAndSettle(t, find.text(_renew));
      await _submitKey(t);

      expect(find.text(error), findsOneWidget);
      expect(find.byType(LicenseKeyForm), findsOneWidget);
      expect(_stored(t), same(before));
    }
  });

  testWidgets('a 401 offers the key form, activating clears the failure', (
    t,
  ) async {
    final db = PosDatabase(NativeDatabase.memory());
    await t.runAsync(
      () =>
          LocalSettingsRepository(db)
              .save(const StoreSettings(setupDone: true)),
    );
    final server = MockClient(
      (request) async => request.url.path.endsWith('/licenses/verify')
          ? http.Response(
              jsonEncode({
                'data': {
                  'branch_id': 'branch-1',
                  'branch_name': 'Cabang Uji',
                  'umkm_name': 'UMKM Uji',
                  'expires_at': '2099-12-31',
                  'sync_token': 'new-token',
                },
              }),
              200,
            )
          : http.Response('', 401),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          licenseStoreProvider.overrideWithValue(
            MemoryLicenseStore(testLicense()),
          ),
          posApiProvider.overrideWithValue(
            PosApi(server, baseUrl: 'http://test'),
          ),
        ],
        child: MaterialApp(
          theme: posTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(child: SyncFields()),
          ),
        ),
      ),
    );
    await settle(t);
    final c = ProviderScope.containerOf(t.element(find.byType(SyncFields)));
    expect(find.byType(LicenseKeyForm), findsNothing);

    await tapAndSettle(t, find.text('Sync sekarang'));
    expect(find.textContaining(const Unauthorized().message), findsOneWidget);
    expect(find.byType(LicenseKeyForm), findsOneWidget);
    expect(find.text(_renew), findsNothing);
    expect(c.read(licenseStatusProvider), LicenseStatus.active);

    await t.enterText(find.byType(TextField), 'POS1.a.b');
    await t.pump();
    await tapAndSettle(t, find.text('Verifikasi'));
    expect(c.read(syncControllerProvider), isA<SyncIdle>());
    expect(find.byType(LicenseKeyForm), findsNothing);
    expect(find.textContaining(const Unauthorized().message), findsNothing);

    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('shows rejected rows after a partial sync', (t) async {
    await _pump(
      t,
      state: SyncDone(
        sent: 1,
        rejected: [
          const SyncRejection(
            entity: 'expenses',
            id: 'e',
            code: 'VALIDATION_FAILED',
          ),
          for (var i = 0; i < 6; i++)
            SyncRejection(
              entity: 'transactions',
              id: '$i',
              code: 'VALIDATION_FAILED',
              message: 'salah $i',
            ),
        ],
      ),
    );

    expect(find.text('7 data ditolak server'), findsOneWidget);
    expect(find.text('expenses · VALIDATION_FAILED'), findsOneWidget);
    expect(
      find.text('transactions · VALIDATION_FAILED · salah 3'),
      findsOneWidget,
    );
    // Paling banyak 5 baris.
    expect(find.textContaining('VALIDATION_FAILED'), findsNWidgets(5));
    expect(find.text('Semua data terkirim.'), findsNothing);
  });

  testWidgets('shows the failure message', (t) async {
    await _pump(t, state: const SyncFailed('Sync terhenti, 2 data belum.'));
    expect(find.text('Sync terhenti, 2 data belum.'), findsOneWidget);
    expect(_button(t).onPressed, isNotNull);
  });

  testWidgets('without a license shows the key form instead of the button', (
    t,
  ) async {
    await _pump(t, licensed: false);
    expect(find.byType(LicenseKeyForm), findsOneWidget);
    expect(find.text(_renew), findsNothing);
    expect(find.text('Sync sekarang'), findsNothing);
    expect(find.textContaining('Belum terkirim'), findsNothing);
  });

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('Sync tab stays usable when the license is expired, '
        '${size.width.toInt()}dp', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final db = PosDatabase(NativeDatabase.memory());
      await t.runAsync(() async {
        await LocalSettingsRepository(db)
            .save(const StoreSettings(setupDone: true));
        await LocalExpenseRepository(db).save(
          category: 'Bahan baku',
          amount: 25000,
          source: ExpensePaymentSource.cash,
          date: DateTime.now(),
          item: 'Susu UHT',
          note: '',
          costType: CostType.variable,
          qty: 1,
        );
      });
      final server = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, Object?>;
        final expenses = (body['expenses'] as List? ?? const []).cast<Map>();
        return http.Response(
          jsonEncode({
            'data': {
              'accepted': <String, int>{},
              'rejected': [
                for (final e in expenses)
                  {
                    'entity': 'expenses',
                    'id': e['id'],
                    'code': 'VALIDATION_FAILED',
                    'errors': {
                      'amount': ['jumlah tidak boleh sebesar itu ' * 4],
                    },
                  },
              ],
              'synced_at': '2026-12-24T07:05:00Z',
            },
          }),
          200,
        );
      });
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            licenseStoreProvider.overrideWithValue(
              MemoryLicenseStore(
                testLicense().copyWith(
                  expiresAt: '2020-01-01',
                  branchName: 'Cabang Jenderal Sudirman Lantai Dasar',
                  umkmName: 'Warung Makan Maju Jaya Sentosa Abadi',
                ),
              ),
            ),
            posApiProvider.overrideWithValue(
              PosApi(server, baseUrl: 'http://test'),
            ),
          ],
          child: const KasirApp(splashMinimum: Duration.zero),
        ),
      );
      await settle(t);
      ProviderScope.containerOf(t.element(find.byType(KasirApp)))
          .read(routerProvider)
          .go('/pengaturan');
      await settle(t);

      await tapAndSettle(t, find.text('Sync'));
      expect(t.takeException(), isNull);
      expect(find.text('Lisensi habis'), findsOneWidget);
      expect(
        find.text('Belum terkirim: 0 transaksi, 1 pengeluaran'),
        findsOneWidget,
      );
      await tapAndSettle(t, find.text('Sync sekarang'));
      await settle(t);
      expect(find.text('1 data ditolak server'), findsOneWidget);
      expect(find.textContaining('Sync terakhir: '), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.pumpWidget(const SizedBox());
      unawaited(db.close());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
