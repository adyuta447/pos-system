import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// Companion tabel tidak diekspor lewat pos_data.dart.
import 'package:pos_data/src/database.dart';
import 'package:pos_data/src/sync_repository.dart';

final _old = DateTime.utc(2020);

/// Jam baca jauh setelah semua baris, supaya syarat updated_at < T terpenuhi.
DateTime _later() => DateTime.utc(2100);

Future<void> _transaction(
  PosDatabase db,
  String id, {
  DateTime? at,
  List<String> items = const [],
}) async {
  final updatedAt = Value(at ?? _old);
  await db
      .into(db.transactions)
      .insert(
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
          updatedAt: updatedAt,
        ),
      );
  for (final itemId in items) {
    await _item(db, itemId, id, at: at);
  }
}

Future<void> _item(
  PosDatabase db,
  String id,
  String transactionId, {
  DateTime? at,
}) => db
    .into(db.transactionItems)
    .insert(
      TransactionItemsCompanion.insert(
        id: id,
        transactionId: transactionId,
        productId: 'p',
        productName: 'p',
        price: 1,
        qty: 1,
        lineTotal: 1,
        updatedAt: Value(at ?? _old),
      ),
    );

Future<void> _expense(
  PosDatabase db,
  String id, {
  DateTime? at,
  DateTime? deletedAt,
}) => db
    .into(db.expenses)
    .insert(
      ExpensesCompanion.insert(
        id: id,
        businessDate: '2020-01-01',
        category: 'Lain',
        amount: 1,
        updatedAt: Value(at ?? _old),
        deletedAt: Value(deletedAt),
      ),
    );

/// Nilai mentah (detik Unix) satu baris.
Future<({int updatedAt, int? syncedAt})> _stamps(
  PosDatabase db,
  String table,
  String id,
) async {
  final row = await db
      .customSelect(
        'SELECT updated_at, synced_at FROM $table WHERE id = ?',
        variables: [Variable.withString(id)],
      )
      .getSingle();
  return (
    updatedAt: row.read<int>('updated_at'),
    syncedAt: row.readNullable<int>('synced_at'),
  );
}

int _seconds(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

List<String> _ids(PendingPage p) => [for (final t in p.transactions) t.id];
List<String> _expenseIds(PendingPage p) => [for (final e in p.expenses) e.id];

void main() {
  late PosDatabase db;
  late SyncRepository repo;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    repo = SyncRepository(db, clock: _later);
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
  });
  tearDown(() => db.close());

  test('new rows are pending, marked rows are not', () async {
    await _transaction(db, 't1', items: ['i1', 'i2']);
    await _expense(db, 'e1');
    await _expense(db, 'e2', deletedAt: _old);

    final page = await repo.readPendingPage();
    expect(_ids(page), ['t1']);
    expect(_expenseIds(page), ['e1', 'e2']);
    expect(page.isEmpty, isFalse);
    expect(page.transactions.single.items.map((i) => i.id), ['i1', 'i2']);
    expect(page.transactions.single.json['items'], hasLength(2));
    expect(page.expenses.last.json['deleted_at'], isNotNull);

    await repo.markSynced(page);
    expect((await repo.readPendingPage()).isEmpty, isTrue);
  });

  test('pending rows come oldest first, then by id', () async {
    await _transaction(db, 'b', at: _old);
    await _transaction(db, 'a', at: DateTime.utc(2021));
    await _transaction(db, 'c', at: _old);
    await _expense(db, 'y', at: DateTime.utc(2021));
    await _expense(db, 'z', at: _old);

    final page = await repo.readPendingPage();
    expect(_ids(page), ['b', 'c', 'a']);
    expect(_expenseIds(page), ['z', 'y']);
  });

  test('transaction is pending when only an item changed', () async {
    await _transaction(db, 't1', items: ['i1', 'i2']);
    await repo.markSynced(await repo.readPendingPage());

    await db.customStatement(
      "UPDATE transaction_items SET qty = 2 WHERE id = 'i2'",
    );

    final page = await repo.readPendingPage();
    expect(_ids(page), ['t1']);
    expect(page.transactions.single.items.map((i) => i.id), ['i1', 'i2']);
  });

  test(
    'item-only change does not leave already synced rows pending forever',
    () async {
      await _transaction(db, 't1', items: ['i1', 'i2']);
      await repo.markSynced(await repo.readPendingPage());
      await db.customStatement(
        "UPDATE transaction_items SET qty = 2 WHERE id = 'i2'",
      );

      await repo.markSynced(await repo.readPendingPage());

      expect((await repo.readPendingPage()).isEmpty, isTrue);
      expect((await _stamps(db, 'transactions', 't1')).updatedAt, _seconds(_old));
      expect(
        (await _stamps(db, 'transaction_items', 'i1')).updatedAt,
        _seconds(_old),
      );
    },
  );

  test('markSynced sets synced_at to the sent updated_at, not now', () async {
    await _transaction(db, 't1', items: ['i1']);
    await _expense(db, 'e1');

    await repo.markSynced(await repo.readPendingPage());

    for (final (table, id) in [
      ('transactions', 't1'),
      ('transaction_items', 'i1'),
      ('expenses', 'e1'),
    ]) {
      expect(await _stamps(db, table, id), (
        updatedAt: _seconds(_old),
        syncedAt: _seconds(_old),
      ), reason: table);
    }
  });

  test('row edited after the read stays pending', () async {
    await _transaction(db, 't1', items: ['i1']);
    await _transaction(db, 't2', items: ['i2']);
    await _expense(db, 'e1');
    final page = await repo.readPendingPage();

    await db.customStatement(
      "UPDATE transactions SET status = 'void' WHERE id = 't1'",
    );
    await db.customStatement(
      "UPDATE transaction_items SET qty = 2 WHERE id = 'i2'",
    );
    await db.customStatement("UPDATE expenses SET amount = 2 WHERE id = 'e1'");
    await repo.markSynced(page);

    final next = await repo.readPendingPage();
    expect(_ids(next), unorderedEquals(['t1', 't2']));
    expect(_expenseIds(next), ['e1']);
  });

  test('item added after the read keeps the transaction pending', () async {
    await _transaction(db, 't1', items: ['i1']);
    final page = await repo.readPendingPage();
    await _item(db, 'i2', 't1');

    await repo.markSynced(page);

    expect(_ids(await repo.readPendingPage()), ['t1']);
  });

  test('row updated in the same second as T is not marked', () async {
    final at = DateTime.utc(2024, 1, 1, 10, 0, 5);
    repo = SyncRepository(
      db,
      clock: () => at.add(const Duration(milliseconds: 900)),
    );
    await _transaction(db, 'same', at: at, items: ['i1']);
    // Transaksi lama, tetapi satu itemnya diubah di detik T: tidak ada yang ditandai.
    await _transaction(db, 'item', items: ['i2']);
    await _item(db, 'i3', 'item', at: at);
    await _expense(db, 'e1', at: at);

    final page = await repo.readPendingPage();
    expect(page.readAt.isAtSameMomentAs(at), isTrue);
    await repo.markSynced(page);

    for (final (table, id) in [
      ('transactions', 'same'),
      ('transaction_items', 'i1'),
      ('transactions', 'item'),
      ('transaction_items', 'i2'),
      ('transaction_items', 'i3'),
      ('expenses', 'e1'),
    ]) {
      expect((await _stamps(db, table, id)).syncedAt, isNull, reason: id);
    }
  });

  test('rejected ids are not marked', () async {
    await _transaction(db, 't1', items: ['i1']);
    await _transaction(db, 't2', items: ['i2']);
    await _expense(db, 'e1');
    await _expense(db, 'e2');

    await repo.markSynced(
      await repo.readPendingPage(),
      rejectedTransactionIds: {'t1'},
      rejectedExpenseIds: {'e2'},
    );

    final next = await repo.readPendingPage();
    expect(_ids(next), ['t1']);
    expect(_expenseIds(next), ['e2']);
    expect((await _stamps(db, 'transaction_items', 'i1')).syncedAt, isNull);
  });

  test('readPendingPage skips ids already sent in this run', () async {
    await _transaction(db, 't1');
    await _transaction(db, 't2');
    await _expense(db, 'e1');
    await _expense(db, 'e2');

    final page = await repo.readPendingPage(
      skipTransactionIds: {'t1'},
      skipExpenseIds: {'e1'},
      maxTransactions: 1,
      maxExpenses: 1,
    );
    expect(_ids(page), ['t2']);
    expect(_expenseIds(page), ['e2']);
  });

  test('page size: 450 pending transactions come as 200, 200, 50', () async {
    await db.transaction(() async {
      for (var i = 0; i < 450; i++) {
        await _transaction(db, 't$i', items: ['i$i']);
      }
    });

    final sizes = <int>[];
    final sent = <String>{};
    while (true) {
      final page = await repo.readPendingPage(skipTransactionIds: sent);
      if (page.isEmpty) break;
      sizes.add(page.transactions.length);
      sent.addAll(_ids(page));
      expect(page.transactions.every((t) => t.items.length == 1), isTrue);
      await repo.markSynced(page);
    }
    expect(sizes, [200, 200, 50]);
    expect(sent, hasLength(450));
  });

  test(
    'readCatalog returns all categories and products, deleted included',
    () async {
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: 'gone',
              name: 'x',
              deletedAt: Value(_old),
              syncedAt: Value(_later()),
            ),
          );
      await db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              id: 'off',
              categoryId: 'gone',
              name: 'x',
              price: 1,
              active: const Value(false),
              deletedAt: Value(_old),
              syncedAt: Value(_later()),
            ),
          );
      await db
          .into(db.storeSettingsTable)
          .insert(StoreSettingsTableCompanion.insert(id: 's'));

      final catalog = await repo.readCatalog();
      expect(catalog.categories.map((c) => c['id']), ['c', 'gone']);
      expect(catalog.products.map((p) => p['id']), ['off', 'p']);
      expect(catalog.settings, contains('work_days_per_week'));
    },
  );

  test('watchPendingCounts follows inserts and marks', () async {
    final counts = <PendingCounts>[];
    final sub = repo.watchPendingCounts().listen(counts.add);
    addTearDown(sub.cancel);
    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

    await settle();
    expect(counts.last, (transactions: 0, expenses: 0));

    await _transaction(db, 't1', items: ['i1']);
    await _expense(db, 'e1');
    await settle();
    expect(counts.last, (transactions: 1, expenses: 1));

    await repo.markSynced(await repo.readPendingPage());
    await settle();
    expect(counts.last, (transactions: 0, expenses: 0));
  });
}
