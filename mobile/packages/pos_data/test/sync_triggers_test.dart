import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// Companion tabel tidak diekspor lewat pos_data.dart.
import 'package:pos_data/src/database.dart';
import 'package:pos_data/src/sync_triggers.dart';

// Daftar sengaja ditulis ulang di sini supaya tabel yang hilang dari daftar asli ketahuan.
const _tables = [
  'store_settings',
  'categories',
  'products',
  'transactions',
  'transaction_items',
  'expenses',
];

final _old = DateTime.utc(2020);
final _oldSeconds = _old.millisecondsSinceEpoch ~/ 1000;

/// Kolom biasa (bukan updated_at/synced_at) yang diubah per tabel.
const _edits = {
  'store_settings': "store_name = 'x'",
  'categories': "name = 'x'",
  'products': 'price = 2',
  'transactions': "status = 'void'",
  'transaction_items': 'qty = 2',
  'expenses': 'amount = 2',
};

/// Satu baris per tabel dengan id = nama tabel dan updated_at = 2020.
Future<void> _seed(PosDatabase db) async {
  await db
      .into(db.storeSettingsTable)
      .insert(
        StoreSettingsTableCompanion.insert(
          id: 'store_settings',
          updatedAt: Value(_old),
        ),
      );
  await db
      .into(db.categories)
      .insert(
        CategoriesCompanion.insert(
          id: 'categories',
          name: 'c',
          updatedAt: Value(_old),
        ),
      );
  await db
      .into(db.products)
      .insert(
        ProductsCompanion.insert(
          id: 'products',
          categoryId: 'categories',
          name: 'p',
          price: 1,
          updatedAt: Value(_old),
        ),
      );
  await db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: 'transactions',
          receiptNo: 'INV-1',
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
  await db
      .into(db.transactionItems)
      .insert(
        TransactionItemsCompanion.insert(
          id: 'transaction_items',
          transactionId: 'transactions',
          productId: 'products',
          productName: 'p',
          price: 1,
          qty: 1,
          lineTotal: 1,
          updatedAt: Value(_old),
        ),
      );
  await db
      .into(db.expenses)
      .insert(
        ExpensesCompanion.insert(
          id: 'expenses',
          businessDate: '2020-01-01',
          category: 'Lain',
          amount: 1,
          updatedAt: Value(_old),
        ),
      );
}

/// Nilai mentah: DateTime disimpan Drift sebagai detik Unix.
Future<int> _updatedAt(PosDatabase db, String table) async {
  final row = await db
      .customSelect(
        'SELECT updated_at FROM $table WHERE id = ?',
        variables: [Variable.withString(table)],
      )
      .getSingle();
  return row.read<int>('updated_at');
}

Future<int> _triggerCount(PosDatabase db) async {
  final row = await db
      .customSelect(
        "SELECT count(*) AS n FROM sqlite_master WHERE type = 'trigger' "
        "AND name LIKE 'trg_%_touch_updated_at'",
      )
      .getSingle();
  return row.read<int>('n');
}

void main() {
  PosDatabase openMemory() {
    final db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    return db;
  }

  test(
    'update without touching updated_at refreshes it, in all six tables',
    () async {
      final db = openMemory();
      await _seed(db);
      final recent = DateTime.utc(2025).millisecondsSinceEpoch ~/ 1000;
      for (final t in _tables) {
        expect(await _updatedAt(db, t), _oldSeconds, reason: t);
        await db.customStatement('UPDATE $t SET ${_edits[t]} WHERE id = ?', [
          t,
        ]);
        expect(await _updatedAt(db, t), greaterThan(recent), reason: t);
      }
    },
  );

  test('update that only sets synced_at keeps updated_at', () async {
    final db = openMemory();
    await _seed(db);
    for (final t in _tables) {
      await db.customStatement(
        'UPDATE $t SET synced_at = updated_at WHERE id = ?',
        [t],
      );
      expect(await _updatedAt(db, t), _oldSeconds, reason: t);
    }
  });

  test('update that sets updated_at itself keeps that value', () async {
    final db = openMemory();
    await _seed(db);
    final explicit = _oldSeconds + 60;
    for (final t in _tables) {
      await db.customStatement('UPDATE $t SET updated_at = ? WHERE id = ?', [
        explicit,
        t,
      ]);
      expect(await _updatedAt(db, t), explicit, reason: t);
    }
  });

  test('migration 18 -> 19 installs the triggers', () async {
    final dir = Directory.systemTemp.createTempSync('pos_migration_triggers');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/pos.sqlite');

    final old = PosDatabase(NativeDatabase(file));
    for (final t in _tables) {
      await old.customStatement(
        'DROP TRIGGER IF EXISTS trg_${t}_touch_updated_at',
      );
    }
    expect(await _triggerCount(old), 0);
    await old.customStatement('PRAGMA user_version = 18');
    await old.close();

    final upgraded = PosDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(await _triggerCount(upgraded), 6);
  });

  test('fresh database has the triggers', () async {
    final db = openMemory();
    expect(await _triggerCount(db), 6);
    await installSyncTriggers(db); // idempoten
    expect(await _triggerCount(db), 6);
  });
}
