import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
// Companion tabel tidak diekspor lewat pos_data.dart.
// ignore: implementation_imports
import 'package:pos_data/src/database.dart';
import 'package:pos_kasir/app/api/pos_api.dart';
import 'package:pos_kasir/app/license/license.dart';
import 'package:pos_kasir/app/license/license_controller.dart';
import 'package:pos_kasir/app/license/license_store.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/app/sync/sync_controller.dart';

final _old = DateTime.utc(2020);
final _syncedAt = DateTime.utc(2026, 12, 24, 7, 5);

/// Semua POST /sync direkam; [reply] menerima nomor request (mulai 1) dan body-nya.
class _Server {
  FutureOr<http.Response?> Function(int n, Map<String, Object?> body)? reply;
  final bodies = <Map<String, Object?>>[];
  final tokens = <String?>[];

  late final client = MockClient((request) async {
    final body = jsonDecode(request.body) as Map<String, Object?>;
    if (request.url.path.endsWith('/licenses/verify')) {
      return _json(200, {
        'data': {
          'branch_id': 'branch-1',
          'branch_name': 'Cabang Uji',
          'umkm_name': 'UMKM Uji',
          'expires_at': '2099-12-31',
          'sync_token': 'new-token',
        },
      });
    }
    bodies.add(body);
    tokens.add(request.headers['authorization']);
    // Sabuk pengaman: loop tak berujung harus gagal, bukan menggantung.
    if (bodies.length > 50) throw StateError('too many requests');
    return await reply?.call(bodies.length, body) ?? _ok(body);
  });
}

http.Response _json(int status, Object body) =>
    http.Response(jsonEncode(body), status);

http.Response _ok(
  Map<String, Object?> body, {
  List<Map<String, Object?>> rejected = const [],
  DateTime? syncedAt,
}) {
  int count(String key) => (body[key] as List?)?.length ?? 0;
  return _json(200, {
    'data': {
      'accepted': {
        for (final key in const [
          'categories',
          'products',
          'transactions',
          'expenses',
        ])
          key: count(key) - rejected.where((r) => r['entity'] == key).length,
      },
      'rejected': rejected,
      'synced_at': (syncedAt ?? _syncedAt).toIso8601String(),
    },
  });
}

List<String> _ids(Map<String, Object?> body, String key) => [
  for (final row in (body[key] as List? ?? const []))
    (row as Map)['id'] as String,
];

Future<void> _transactions(PosDatabase db, int count) => db.batch((b) {
  for (var i = 0; i < count; i++) {
    final id = 't${'$i'.padLeft(4, '0')}';
    b.insert(
      db.transactions,
      TransactionsCompanion.insert(
        id: id,
        receiptNo: 'INV-$id',
        businessDate: '2020-01-01',
        paymentMethod: 'cash',
        subtotal: 1,
        taxName: 'PPN',
        taxRateBp: 0,
        taxInclusive: false,
        taxAmount: 0,
        total: 1,
        received: 1,
        changeAmount: 0,
        updatedAt: Value(_old),
      ),
    );
    b.insert(
      db.transactionItems,
      TransactionItemsCompanion.insert(
        id: 'i-$id',
        transactionId: id,
        productId: 'p',
        productName: 'p',
        price: 1,
        qty: 1,
        lineTotal: 1,
        updatedAt: Value(_old),
      ),
    );
  }
});

Future<void> _expenses(PosDatabase db, int count) => db.batch((b) {
  for (var i = 0; i < count; i++) {
    b.insert(
      db.expenses,
      ExpensesCompanion.insert(
        id: 'e${'$i'.padLeft(4, '0')}',
        businessDate: '2020-01-01',
        category: 'Lain',
        amount: 1,
        updatedAt: Value(_old),
      ),
    );
  }
});

/// Menunda write sampai [release] diselesaikan.
class _GatedStore extends MemoryLicenseStore {
  _GatedStore(super.entry);

  Completer<void>? release;

  @override
  Future<void> write(LicenseEntry entry) async {
    final gate = release;
    release = null;
    await gate?.future;
    await super.write(entry);
  }
}

/// Semua write gagal, seperti secure storage yang rusak.
class _BrokenStore extends MemoryLicenseStore {
  _BrokenStore(super.entry);

  @override
  Future<void> write(LicenseEntry entry) async => throw StateError('rusak');
}

void main() {
  late PosDatabase db;
  late _Server server;
  late MemoryLicenseStore store;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    server = _Server();
    store = MemoryLicenseStore(testLicense());
    await LocalSettingsRepository(db)
        .save(const StoreSettings(setupDone: true));
    await db
        .into(db.categories)
        .insert(CategoriesCompanion.insert(id: 'c', name: 'c'));
    await db
        .into(db.products)
        .insert(
          ProductsCompanion.insert(
            id: 'p',
            categoryId: 'c',
            name: 'p',
            price: 1,
          ),
        );
    await db
        .into(db.products)
        .insert(
          ProductsCompanion.insert(
            id: 'deleted',
            categoryId: 'c',
            name: 'x',
            price: 1,
            active: const Value(false),
            deletedAt: Value(_old),
          ),
        );
  });
  tearDown(() => db.close());

  ProviderContainer container({DateTime? now}) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now ?? DateTime.utc(2050)),
        licenseStoreProvider.overrideWithValue(store),
        posApiProvider.overrideWithValue(
          PosApi(server.client, baseUrl: 'http://test'),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<SyncState> run(ProviderContainer c) async {
    await c.read(syncControllerProvider.notifier).run();
    return c.read(syncControllerProvider);
  }

  Future<PendingCounts> pending() =>
      SyncRepository(db).watchPendingCounts().first;

  String failure(SyncState state) => (state as SyncFailed).message;

  test('first request carries settings, categories and all products; later '
      'ones do not', () async {
    await _transactions(db, 1);
    await _expenses(db, 1);
    final state = await run(container());

    expect(server.bodies, hasLength(2));
    final first = server.bodies[0];
    expect(first.keys, {'device_id', 'settings', 'categories', 'products'});
    expect(first['device_id'], 'test-device');
    expect(_ids(first, 'categories'), ['c']);
    expect(_ids(first, 'products'), ['deleted', 'p']);
    final second = server.bodies[1];
    expect(second.keys, {'device_id', 'transactions', 'expenses'});
    expect(_ids(second, 'transactions'), ['t0000']);
    expect(_ids(second, 'expenses'), ['e0000']);
    expect(server.tokens, everyElement('Bearer test-token'));
    // Jumlah accepted dari semua batch: 1 kategori, 2 produk, 1 + 1.
    expect((state as SyncDone).sent, 5);
    expect(state.rejected, isEmpty);
  });

  test(
    '450 transactions go out as 200, 200, 50 and all end up synced',
    () async {
      await _transactions(db, 450);
      final c = container();
      final states = <SyncState>[];
      c.listen(syncControllerProvider, (_, s) => states.add(s));
      final state = await run(c);

      expect(state, isA<SyncDone>());
      expect(
        [for (final b in server.bodies.skip(1)) _ids(b, 'transactions').length],
        [200, 200, 50],
      );
      expect(await pending(), (transactions: 0, expenses: 0));
      expect([
        for (final s in states.whereType<SyncRunning>())
          (s.batch, s.totalBatches),
      ], containsAllInOrder([(1, 4), (2, 4), (3, 4), (4, 4)]));
    },
  );

  test('connection drop on batch 3 keeps batches 1-2 synced and the rest '
      'pending', () async {
    await _transactions(db, 450);
    await _expenses(db, 3);
    server.reply = (n, _) =>
        n == 3 ? throw http.ClientException('putus') : null;
    final state = await run(container());

    expect(
      failure(state),
      'Sync terhenti, 250 data belum terkirim. '
      '${const NetworkFailure().message}',
    );
    // Tanpa retry otomatis.
    expect(server.bodies, hasLength(3));
    expect(await pending(), (transactions: 250, expenses: 0));
    // Batch 2 adalah respons 200 terakhir, walau sync-nya gagal.
    expect((await store.read())!.lastSyncedAt, _syncedAt);
  });

  test('last sync is the time of the latest 200 response', () async {
    await _transactions(db, 450);
    server.reply = (n, body) => n == 3
        ? throw http.ClientException('putus')
        : _ok(body, syncedAt: _syncedAt.add(Duration(minutes: n)));
    await run(container());

    expect(
      (await store.read())!.lastSyncedAt,
      _syncedAt.add(const Duration(minutes: 2)),
    );
  });

  test('a run without any 200 response records no sync time', () async {
    server.reply = (_, _) => http.Response('', 500);
    expect(await run(container()), isA<SyncFailed>());
    expect((await store.read())!.lastSyncedAt, isNull);
  });

  test('a device that never had products sends no products key', () async {
    await db.delete(db.products).go();
    expect(await run(container()), isA<SyncDone>());

    expect(server.bodies.first.keys, {'device_id', 'settings', 'categories'});
  });

  test('a device with only deleted products still sends them', () async {
    await (db.delete(db.products)..where((p) => p.id.equals('p'))).go();
    await run(container());

    expect(_ids(server.bodies.first, 'products'), ['deleted']);
  });

  test('a failed license write does not fail a completed sync', () async {
    store = _BrokenStore(testLicense());
    await _transactions(db, 1);

    expect(await run(container()), isA<SyncDone>());
    expect(await pending(), (transactions: 0, expenses: 0));
  });

  test('a failed license write still shows the revoked message', () async {
    store = _BrokenStore(testLicense());
    server.reply = (_, _) => _json(403, {'code': 'LICENSE_REVOKED'});

    expect(failure(await run(container())), const LicenseRevoked().message);
  });

  test('a container disposed during the run does not throw', () async {
    await _transactions(db, 1);
    final c = container();
    server.reply = (_, _) {
      c.dispose();
      return null;
    };

    await expectLater(c.read(syncControllerProvider.notifier).run(), completes);
  });

  test('rejected rows do not loop and stay pending', () async {
    await _transactions(db, 2);
    await _expenses(db, 2);
    server.reply = (n, body) => _ok(
      body,
      rejected: [
        for (final (key, id) in [
          ('transactions', 't0000'),
          ('expenses', 'e0001'),
        ])
          if (_ids(body, key).contains(id))
            {
              'entity': key,
              'id': id,
              'code': 'VALIDATION_FAILED',
              'errors': {
                'x': ['salah'],
              },
            },
      ],
    );
    final state = await run(container()) as SyncDone;

    expect(server.bodies, hasLength(2));
    expect([for (final r in state.rejected) r.id], ['t0000', 'e0001']);
    expect(state.rejected.first.message, 'salah');
    expect(await pending(), (transactions: 1, expenses: 1));
  });

  test(
    'rows changed at or after the read second are sent once per run',
    () async {
      await _transactions(db, 3);
      await _expenses(db, 3);
      // Jam di belakang data: tidak ada baris yang boleh ditandai.
      final state = await run(container(now: DateTime.utc(2019)));

      expect(state, isA<SyncDone>());
      expect(server.bodies, hasLength(2));
      expect(await pending(), (transactions: 3, expenses: 3));
    },
  );

  test('413 halves the page and retries', () async {
    await _transactions(db, 10);
    await _expenses(db, 4);
    server.reply = (_, body) => _ids(body, 'transactions').length > 3
        ? http.Response('<html>too large</html>', 413)
        : null;
    final state = await run(container());

    expect(state, isA<SyncDone>());
    expect(
      [for (final b in server.bodies.skip(1)) _ids(b, 'transactions').length],
      [10, 5, 2, 2, 2, 2, 2],
    );
    expect(await pending(), (transactions: 0, expenses: 0));
  });

  test('413 on a single row fails instead of retrying forever', () async {
    await _transactions(db, 2);
    server.reply = (n, _) => n == 1 ? null : http.Response('', 413);
    final state = await run(container());

    expect(
      failure(state),
      'Sync terhenti, 2 data belum terkirim. '
      '${const PayloadTooLarge().message}',
    );
    expect(server.bodies, hasLength(3));
  });

  test('413 on the catalog batch fails without retrying', () async {
    server.reply = (_, _) => http.Response('', 413);
    expect(await run(container()), isA<SyncFailed>());
    expect(server.bodies, hasLength(1));
  });

  test('401 fails with the token message and keeps the license', () async {
    server.reply = (_, _) => http.Response('', 401);
    final state = await run(container());

    expect(failure(state), contains(const Unauthorized().message));
    expect((state as SyncFailed).needsKey, isTrue);
    expect((await store.read())!.revoked, isFalse);
  });

  test('only a 401 asks for a new key', () async {
    server.reply = (_, _) => http.Response('', 500);
    expect((await run(container()) as SyncFailed).needsKey, isFalse);
  });

  test('a new license token clears the last result', () async {
    server.reply = (_, _) => _json(403, {'code': 'LICENSE_REVOKED'});
    final c = container();
    expect(await run(c), isA<SyncFailed>());

    await c.read(licenseProvider.notifier).activate('POS1.a.b');
    await pumpEventQueue();

    expect(c.read(syncControllerProvider), isA<SyncIdle>());
  });

  test('a license update with the same token keeps the result', () async {
    final c = container();
    expect(await run(c), isA<SyncDone>());

    await c.read(licenseProvider.notifier).recordSync(DateTime.utc(2030));
    await pumpEventQueue();

    expect(c.read(syncControllerProvider), isA<SyncDone>());
  });

  test('neither a new token nor reset() interrupts a running sync', () async {
    final c = container();
    final states = <SyncState>[];
    c.listen(syncControllerProvider, (_, s) => states.add(s));
    server.reply = (_, _) async {
      await c.read(licenseProvider.notifier).activate('POS1.a.b');
      c.read(syncControllerProvider.notifier).reset();
      await pumpEventQueue();
      return null;
    };

    expect(await run(c), isA<SyncDone>());
    expect(states.whereType<SyncIdle>(), isEmpty);
  });

  test('403 LICENSE_REVOKED marks the license revoked', () async {
    server.reply = (_, _) => _json(403, {'code': 'LICENSE_REVOKED'});
    final c = container();
    final state = await run(c);

    expect(failure(state), const LicenseRevoked().message);
    expect((await store.read())!.revoked, isTrue);
    expect(c.read(licenseStatusProvider), LicenseStatus.revoked);
  });

  test('a license activated during the run is not marked revoked', () async {
    final c = container();
    server.reply = (_, _) async {
      await c.read(licenseProvider.notifier).activate('POS1.a.b');
      return _json(403, {'code': 'LICENSE_REVOKED'});
    };
    expect(await run(c), isA<SyncFailed>());

    final saved = (await store.read())!;
    expect(saved.syncToken, 'new-token');
    expect(saved.revoked, isFalse);
    expect(c.read(licenseStatusProvider), LicenseStatus.active);
  });

  test('recording the sync keeps a license activated during the run', () async {
    final c = container();
    server.reply = (_, _) async {
      await c.read(licenseProvider.notifier).activate('POS1.a.b');
      return null;
    };
    expect(await run(c), isA<SyncDone>());

    final saved = (await store.read())!;
    expect(saved.syncToken, 'new-token');
    expect(saved.lastSyncedAt, _syncedAt);
  });

  test(
    'a write still in progress is not overwritten by stale license state',
    () async {
      final gated = _GatedStore(testLicense());
      store = gated;
      final c = container();
      await c.read(licenseProvider.future);
      final controller = c.read(licenseProvider.notifier);

      final gate = gated.release = Completer<void>();
      final activation = controller.activate('POS1.a.b');
      await pumpEventQueue();
      final record = controller.recordSync(_syncedAt);
      await pumpEventQueue();
      gate.complete();
      await Future.wait([activation, record]);

      final saved = (await gated.read())!;
      expect(saved.syncToken, 'new-token');
      expect(saved.lastSyncedAt, _syncedAt);
    },
  );

  test('run() twice concurrently sends once', () async {
    await _transactions(db, 1);
    final c = container();
    final controller = c.read(syncControllerProvider.notifier);
    await Future.wait([controller.run(), controller.run()]);

    expect(server.bodies, hasLength(2));
    expect(c.read(syncControllerProvider), isA<SyncDone>());
  });

  test('success records last sync time from the server', () async {
    await _transactions(db, 1);
    final last = DateTime.utc(2026, 12, 24, 8);
    server.reply = (n, body) => _ok(body, syncedAt: n == 1 ? null : last);
    await run(container());

    expect((await store.read())!.lastSyncedAt, last);
  });

  test('without a license nothing is sent', () async {
    store = MemoryLicenseStore();
    final state = await run(container());

    expect(failure(state), 'Belum ada lisensi. Masukkan license key dulu.');
    expect(server.bodies, isEmpty);
  });

  test('missing store settings ends in a generic failure', () async {
    await db.customStatement('DELETE FROM store_settings');
    expect(failure(await run(container())), 'Sync gagal. Coba lagi.');
  });

  test(
    'a non-ApiFailure error ends in a generic failure and can be retried',
    () async {
      server.reply = (n, _) => n == 1 ? throw ArgumentError('bug') : null;
      final c = container();
      expect(failure(await run(c)), 'Sync gagal. Coba lagi.');
      expect(await run(c), isA<SyncDone>());
    },
  );
}
