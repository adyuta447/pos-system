import 'package:drift/drift.dart';

import 'database.dart';
import 'sync_payload.dart';

typedef PendingCounts = ({int transactions, int expenses});

class SyncCatalog {
  SyncCatalog({
    required this.settings,
    required this.categories,
    required this.products,
  });

  final Map<String, Object?> settings;

  /// Daftar lengkap, termasuk yang terhapus atau nonaktif: server menganggap yang tidak ada
  /// di daftar sebagai terhapus.
  final List<Map<String, Object?>> categories;
  final List<Map<String, Object?>> products;
}

class PendingPage {
  PendingPage({
    required this.readAt,
    required this.transactions,
    required this.expenses,
  });

  /// Jam baca, dibulatkan ke bawah ke detik.
  final DateTime readAt;
  final List<PendingTransaction> transactions;
  final List<PendingExpense> expenses;

  bool get isEmpty => transactions.isEmpty && expenses.isEmpty;
}

class PendingTransaction {
  PendingTransaction({
    required this.id,
    required this.updatedAt,
    required this.items,
    required this.json,
  });

  final String id;
  final DateTime updatedAt;
  final List<({String id, DateTime updatedAt})> items;
  final Map<String, Object?> json;
}

class PendingExpense {
  PendingExpense({
    required this.id,
    required this.updatedAt,
    required this.json,
  });

  final String id;
  final DateTime updatedAt;
  final Map<String, Object?> json;
}

const _pending = '(synced_at IS NULL OR updated_at > synced_at)';

/// Item yang berubah membuat transaksinya ikut belum terkirim.
const _pendingTransaction =
    '($_pending OR id IN '
    '(SELECT transaction_id FROM transaction_items WHERE $_pending))';

/// Drift menyimpan DateTime sebagai detik Unix.
int _seconds(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

class SyncRepository {
  SyncRepository(this.db, {this.clock = DateTime.now});

  final PosDatabase db;
  final DateTime Function() clock;

  Future<SyncCatalog> readCatalog() => db.transaction(() async {
    final settings = await db.select(db.storeSettingsTable).getSingle();
    final categories = await (db.select(
      db.categories,
    )..orderBy([(c) => OrderingTerm(expression: c.id)])).get();
    final products = await (db.select(
      db.products,
    )..orderBy([(p) => OrderingTerm(expression: p.id)])).get();
    return SyncCatalog(
      settings: settingsJson(settings),
      categories: categories.map(categoryJson).toList(),
      products: products.map(productJson).toList(),
    );
  });

  /// [skipTransactionIds]/[skipExpenseIds]: yang sudah dikirim di sync ini tetapi masih
  /// belum terkirim (ditolak, atau diubah di detik yang sama dengan jam baca).
  Future<PendingPage> readPendingPage({
    Set<String> skipTransactionIds = const {},
    Set<String> skipExpenseIds = const {},
    int maxTransactions = 200,
    int maxExpenses = 500,
  }) {
    // Diambil sebelum query: edit sesudah pembacaan pasti punya updated_at >= T.
    final readAt = DateTime.fromMillisecondsSinceEpoch(
      _seconds(clock()) * 1000,
    );
    return db.transaction(() async {
      final transactionIds = await _pendingIds(
        'transactions',
        _pendingTransaction,
        skipTransactionIds,
        maxTransactions,
      );
      final expenseIds = await _pendingIds(
        'expenses',
        _pending,
        skipExpenseIds,
        maxExpenses,
      );

      final transactions =
          await (db.select(db.transactions)
                ..where((t) => t.id.isIn(transactionIds))
                ..orderBy([
                  (t) => OrderingTerm(expression: t.updatedAt),
                  (t) => OrderingTerm(expression: t.id),
                ]))
              .get();
      final items =
          await (db.select(db.transactionItems)
                ..where((i) => i.transactionId.isIn(transactionIds))
                ..orderBy([(i) => OrderingTerm(expression: i.id)]))
              .get();
      final itemsByTransaction = <String, List<TransactionItemRow>>{};
      for (final i in items) {
        (itemsByTransaction[i.transactionId] ??= []).add(i);
      }
      final expenses =
          await (db.select(db.expenses)
                ..where((e) => e.id.isIn(expenseIds))
                ..orderBy([
                  (e) => OrderingTerm(expression: e.updatedAt),
                  (e) => OrderingTerm(expression: e.id),
                ]))
              .get();

      return PendingPage(
        readAt: readAt,
        transactions: [
          for (final t in transactions)
            PendingTransaction(
              id: t.id,
              updatedAt: t.updatedAt,
              items: [
                for (final i in itemsByTransaction[t.id] ?? const [])
                  (id: i.id, updatedAt: i.updatedAt),
              ],
              json: transactionJson(t, itemsByTransaction[t.id] ?? const []),
            ),
        ],
        expenses: [
          for (final e in expenses)
            PendingExpense(
              id: e.id,
              updatedAt: e.updatedAt,
              json: expenseJson(e),
            ),
        ],
      );
    });
  }

  /// [skip] disaring di Dart supaya tidak terbentur batas jumlah variabel SQLite.
  Future<List<String>> _pendingIds(
    String table,
    String where,
    Set<String> skip,
    int max,
  ) async {
    final rows = await db
        .customSelect(
          'SELECT id FROM $table WHERE $where ORDER BY updated_at, id',
        )
        .get();
    return rows
        .map((r) => r.read<String>('id'))
        .where((id) => !skip.contains(id))
        .take(max)
        .toList();
  }

  /// Hanya dipanggil setelah server membalas 200 untuk [page]. Baris yang diubah di detik
  /// jam baca atau sesudahnya tidak ditandai, jadi ikut terkirim lagi.
  Future<void> markSynced(
    PendingPage page, {
    Set<String> rejectedTransactionIds = const {},
    Set<String> rejectedExpenseIds = const {},
  }) => db.transaction(() async {
    bool beforeRead(DateTime d) => d.isBefore(page.readAt);

    for (final t in page.transactions) {
      if (rejectedTransactionIds.contains(t.id) ||
          !beforeRead(t.updatedAt) ||
          !t.items.every((i) => beforeRead(i.updatedAt))) {
        continue;
      }
      await _mark(db.transactions, t.id, t.updatedAt);
      for (final i in t.items) {
        await _mark(db.transactionItems, i.id, i.updatedAt);
      }
    }
    for (final e in page.expenses) {
      if (rejectedExpenseIds.contains(e.id) || !beforeRead(e.updatedAt)) {
        continue;
      }
      await _mark(db.expenses, e.id, e.updatedAt);
    }
  });

  /// `synced_at IS NOT ?` wajib: menulis ulang synced_at yang sama tidak mengubah apa pun
  /// bagi trigger sync, sehingga updated_at disegarkan dan baris itu belum terkirim lagi.
  Future<void> _mark(TableInfo table, String id, DateTime sentUpdatedAt) {
    final sent = Variable.withInt(_seconds(sentUpdatedAt));
    return db.customUpdate(
      'UPDATE ${table.actualTableName} SET synced_at = ? '
      'WHERE id = ? AND updated_at = ? AND synced_at IS NOT ?',
      variables: [sent, Variable.withString(id), sent, sent],
      updates: {table},
      updateKind: UpdateKind.update,
    );
  }

  Stream<PendingCounts> watchPendingCounts() => db
      .customSelect(
        'SELECT '
        '(SELECT count(*) FROM transactions WHERE $_pendingTransaction) AS t, '
        '(SELECT count(*) FROM expenses WHERE $_pending) AS e',
        readsFrom: {db.transactions, db.transactionItems, db.expenses},
      )
      .watchSingle()
      .map(
        (r) => (transactions: r.read<int>('t'), expenses: r.read<int>('e')),
      );
}
