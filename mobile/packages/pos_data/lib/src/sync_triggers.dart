import 'database.dart';

/// Tabel yang ikut sync.
const syncedTables = [
  'store_settings',
  'categories',
  'products',
  'transactions',
  'transaction_items',
  'expenses',
];

/// Segarkan updated_at bila UPDATE tidak menyentuhnya, supaya baris itu terhitung belum
/// terkirim. UPDATE yang hanya mengubah synced_at (checkpoint sync) dilewati.
/// recursive_triggers harus tetap mati (bawaan SQLite). Aman dipanggil berulang.
Future<void> installSyncTriggers(PosDatabase db) async {
  for (final t in syncedTables) {
    await db.customStatement('''
CREATE TRIGGER IF NOT EXISTS trg_${t}_touch_updated_at
AFTER UPDATE ON $t
WHEN NEW.updated_at IS OLD.updated_at AND NEW.synced_at IS OLD.synced_at
BEGIN
  UPDATE $t SET updated_at = CAST(strftime('%s', 'now') AS INTEGER) WHERE id = NEW.id;
END
''');
  }
}
