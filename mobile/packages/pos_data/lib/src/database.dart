import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:pos_core/pos_core.dart' show variableExpenseCategories;

import 'tables.dart';
import 'repositories.dart' show retireAppliances;
import 'sync_triggers.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    StoreSettingsTable,
    Users,
    Categories,
    Subcategories,
    Products,
    StockMovements,
    Transactions,
    TransactionItems,
    Expenses,
    Consumables,
    ProductCostComponents,
    ProductConsumables,
    WhatsappMessages,
    ActivityLog,
    PriceEvents,
    PriceEventItems,
  ],
)
class PosDatabase extends _$PosDatabase {
  /// Tanpa [executor]: file SQLite `pos` di perangkat. Test memakai NativeDatabase.memory().
  PosDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'pos',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  /// Naikkan setiap ada perubahan skema, tambah langkah di [migration], dan uji sebelum rilis.
  static const currentSchemaVersion = 19;

  @override
  int get schemaVersion => currentSchemaVersion;

  Future<void> _ensureExpenseItemColumn() async {
    final cols = await customSelect("PRAGMA table_info('expenses')").get();
    final hasItem = cols.any((r) => r.read<String>('name') == 'item');
    if (!hasItem) {
      await customStatement('ALTER TABLE expenses ADD COLUMN item TEXT');
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await installSyncTriggers(this);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(expenses);
      }
      if (from < 4) {
        await _ensureExpenseItemColumn();
      }
      if (from < 5) {
        await m.createTable(consumables);
        await m.createTable(productCostComponents);
        await m.createTable(productConsumables);
        await m.createIndex(idxProductCostComponentsProductId);
        await m.createIndex(idxProductConsumablesProductId);
        // Produk lama: HPP belum diatur (null), bukan 0.
        await m.addColumn(products, products.hpp);
        await m.addColumn(transactionItems, transactionItems.hpp);
        // Kolom ongkir delivery (spec Step 5) ikut v5 karena v5 belum dirilis.
        await m.addColumn(transactions, transactions.deliveryFee);
        await m.addColumn(transactions, transactions.deliveryCourier);
        await m.addColumn(transactions, transactions.deliveryFeeSource);
        await m.addColumn(storeSettingsTable, storeSettingsTable.plnTariffSen);
        await m.addColumn(
          storeSettingsTable,
          storeSettingsTable.daysOpenPerMonth,
        );
        // Tabel expenses yang baru dibuat di langkah from < 2 sudah berisi kolom v5.
        if (from >= 2) {
          await m.addColumn(expenses, expenses.costType);
          await m.addColumn(expenses, expenses.consumableId);
          await m.addColumn(expenses, expenses.qty);
          await m.addColumn(expenses, expenses.isPlnBill);
        }
        // Jenis biaya dari kategori: kolom default 'fixed', kategori variabel diubah di sini.
        final cats = variableExpenseCategories.toList();
        await customUpdate(
          "UPDATE expenses SET cost_type = 'variable' "
          'WHERE category IN (${List.filled(cats.length, '?').join(', ')})',
          variables: [for (final c in cats) Variable.withString(c)],
          updates: {expenses},
        );
      }
      if (from < 6) {
        // Takaran bahan baku kini × 1000 (supaya 0,5 pcs bisa); tabel tidak berubah.
        await customUpdate(
          'UPDATE product_consumables SET weight = weight * 1000 WHERE consumable_id IN '
          "(SELECT id FROM consumables WHERE kind = 'ingredient')",
          updates: {productConsumables},
        );
      }
      if (from < 7) {
        await m.addColumn(storeSettingsTable, storeSettingsTable.brandColor);
      }
      if (from < 8) {
        // v8: riwayat pesan WhatsApp (kirim ulang dan pesan massal).
        await m.createTable(whatsappMessages);
      }
      if (from < 9) {
        await m.addColumn(storeSettingsTable, storeSettingsTable.qrisImagePath);
      }
      if (from < 10) {
        await m.addColumn(storeSettingsTable, storeSettingsTable.colorScheme);
      }
      if (from < 11) {
        await m.addColumn(
          storeSettingsTable,
          storeSettingsTable.customCouriers,
        );
      }
      if (from < 12) {
        await m.addColumn(transactions, transactions.deliveryFeeCharged);
      }
      if (from < 13) {
        await m.createTable(activityLog);
      }
      if (from < 14) {
        await m.createTable(subcategories);
        await m.createIndex(idxSubcategoriesCategoryId);
        await m.addColumn(products, products.subcategoryId);
      }
      if (from < 15) {
        await m.createTable(priceEvents);
        await m.createTable(priceEventItems);
        await m.createIndex(idxPriceEventItemsEventId);
        await m.addColumn(transactionItems, transactionItems.normalPrice);
        await m.addColumn(storeSettingsTable, storeSettingsTable.showSavings);
        // Tabel consumables yang baru dibuat di langkah from < 5 sudah berisi kolom ini.
        if (from >= 5) {
          await m.addColumn(consumables, consumables.includedInRent);
          await m.addColumn(consumables, consumables.monthlyQuota);
        }
      }
      if (from < 16) {
        await m.addColumn(
          storeSettingsTable,
          storeSettingsTable.workDaysPerWeek,
        );
        await m.addColumn(storeSettingsTable, storeSettingsTable.closedDates);
        // Pindahkan hari buka per bulan lama ke hari kerja per minggu terdekat.
        await customStatement(
          'UPDATE store_settings SET work_days_per_week = '
          'CASE WHEN days_open_per_month >= 27 THEN 7 '
          'WHEN days_open_per_month <= 22 THEN 5 ELSE 6 END',
        );
      }
      if (from < 17) {
        await m.addColumn(transactions, transactions.discount);
      }
      if (from < 18) {
        await retireAppliances(this);
      }
      if (from < 19) {
        await installSyncTriggers(this);
      }
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await _ensureExpenseItemColumn();
    },
  );
}
