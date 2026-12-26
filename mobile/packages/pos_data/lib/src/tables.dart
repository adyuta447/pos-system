import 'package:drift/drift.dart';

/// PRD: setiap tabel punya created_at, updated_at, deleted_at (soft delete), synced_at
/// (null selama pre-launch). Primary key UUID v7 string.
mixin SyncColumns on Table {
  TextColumn get id => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SettingsRow')
class StoreSettingsTable extends Table with SyncColumns {
  @override
  String get tableName => 'store_settings';

  BoolColumn get setupDone => boolean().withDefault(const Constant(false))();
  TextColumn get storeName => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get receiptHeader => text().withDefault(const Constant(''))();
  TextColumn get receiptFooter => text().withDefault(const Constant(''))();
  TextColumn get logoPath => text().nullable()();
  TextColumn get receiptPrefix => text().withDefault(const Constant('INV'))();
  BoolColumn get dailyReset => boolean().withDefault(const Constant(true))();
  BoolColumn get taxEnabled => boolean().withDefault(const Constant(false))();
  TextColumn get taxName => text().withDefault(const Constant('PPN'))();
  IntColumn get taxRateBp => integer().withDefault(const Constant(1100))();
  BoolColumn get taxInclusive => boolean().withDefault(const Constant(false))();
  TextColumn get paper => text().withDefault(const Constant('mm58'))();
  TextColumn get printerAddress => text().nullable()();
  TextColumn get printerName => text().nullable()();

  /// Sen per kWh (Rp1.444,70 = 144470).
  IntColumn get plnTariffSen => integer().withDefault(const Constant(144470))();

  /// Dipakai v5-v15; sekarang tidak dibaca (diganti [workDaysPerWeek] dan [closedDates]).
  IntColumn get daysOpenPerMonth => integer().withDefault(const Constant(26))();
  IntColumn get workDaysPerWeek => integer().withDefault(const Constant(6))();

  /// Tanggal libur tambahan, satu per baris (yyyy-MM-dd).
  TextColumn get closedDates => text().withDefault(const Constant(''))();

  /// ARGB; null = warna bawaan (hitam).
  IntColumn get brandColor => integer().nullable()();

  /// 'warm' | 'light' | 'dark'.
  TextColumn get colorScheme => text().withDefault(const Constant('warm'))();

  /// Path gambar QRIS toko; null = belum dipasang.
  TextColumn get qrisImagePath => text().nullable()();

  /// Kurir buatan toko, satu per baris.
  TextColumn get customCouriers => text().withDefault(const Constant(''))();

  /// Cetak baris "Potongan harga" di struk.
  BoolColumn get showSavings => boolean().withDefault(const Constant(false))();
}

/// Satu pengguna default di pre-launch; kolom role disiapkan untuk v1.0.
@DataClassName('UserRow')
class Users extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get photoPath => text().nullable()();
  TextColumn get role => text().withDefault(const Constant('owner'))();
}

@DataClassName('CategoryRow')
class Categories extends Table with SyncColumns {
  TextColumn get name => text()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}

@TableIndex(name: 'idx_subcategories_category_id', columns: {#categoryId})
@DataClassName('SubcategoryRow')
class Subcategories extends Table with SyncColumns {
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get name => text()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}

@TableIndex(name: 'idx_products_name', columns: {#name})
@DataClassName('ProductRow')
class Products extends Table with SyncColumns {
  TextColumn get categoryId => text().references(Categories, #id)();

  /// Opsional, tanpa FK (SQLite menolak DROP COLUMN pada kolom ber-FK). Repository
  /// menjaga agar selalu milik [categoryId].
  TextColumn get subcategoryId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get sku => text().nullable()();
  IntColumn get price => integer()();
  IntColumn get stock => integer().withDefault(const Constant(0))();
  IntColumn get minStock => integer().withDefault(const Constant(0))();
  TextColumn get photoPath => text().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();

  /// Cache HPP per porsi dari komponen biaya; null = belum diatur.
  IntColumn get hpp => integer().nullable()();
}

/// Biaya variabel yang dipakai bersama: gas/minyak (yield) atau listrik alat (appliance).
@DataClassName('ConsumableRow')
class Consumables extends Table with SyncColumns {
  TextColumn get name => text()();

  /// 'yield' | 'appliance'
  TextColumn get kind => text()();
  TextColumn get unitLabel => text().withDefault(const Constant(''))();
  IntColumn get lastPrice => integer().withDefault(const Constant(0))();
  IntColumn get portionsPerUnit => integer().nullable()();
  IntColumn get watt => integer().nullable()();
  IntColumn get cookMinutes => integer().nullable()();
  IntColumn get warmWatt => integer().withDefault(const Constant(0))();
  IntColumn get warmMinutes => integer().withDefault(const Constant(0))();
  IntColumn get portionsPerCook => integer().nullable()();

  /// Sudah dibayar lewat sewa; [monthlyQuota] = jatah per bulan (null = tanpa batas).
  BoolColumn get includedInRent =>
      boolean().withDefault(const Constant(false))();
  IntColumn get monthlyQuota => integer().nullable()();
}

/// Komponen biaya langsung per porsi (ayam, nasi, kemasan). Diganti utuh setiap simpan.
@TableIndex(
  name: 'idx_product_cost_components_product_id',
  columns: {#productId},
)
@DataClassName('ProductCostComponentRow')
class ProductCostComponents extends Table with SyncColumns {
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get name => text()();
  IntColumn get costPerPortion => integer()();
}

/// Bahan habis pakai yang dipakai produk, dengan bobot pemakaian (default 1).
@TableIndex(name: 'idx_product_consumables_product_id', columns: {#productId})
@DataClassName('ProductConsumableRow')
class ProductConsumables extends Table with SyncColumns {
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get consumableId => text().references(Consumables, #id)();
  IntColumn get weight => integer().withDefault(const Constant(1))();
}

@DataClassName('StockMovementRow')
class StockMovements extends Table with SyncColumns {
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get type => text()();
  IntColumn get qtyChange => integer()();
  IntColumn get stockAfter => integer()();
  TextColumn get note => text().nullable()();
  TextColumn get transactionId => text().nullable()();
}

@TableIndex(name: 'idx_transactions_created_at', columns: {#createdAt})
@TableIndex(name: 'idx_transactions_business_date', columns: {#businessDate})
@DataClassName('TransactionRow')
class Transactions extends Table with SyncColumns {
  TextColumn get receiptNo => text().unique()();

  /// Tanggal lokal yyyy-MM-dd, dipakai untuk nomor struk harian dan filter riwayat.
  TextColumn get businessDate => text()();
  TextColumn get orderType => text().withDefault(const Constant('Dine in'))();
  TextColumn get paymentMethod => text()();
  IntColumn get subtotal => integer()();

  /// Diskon dalam rupiah dari [subtotal], sebelum pajak.
  IntColumn get discount => integer().withDefault(const Constant(0))();
  TextColumn get taxName => text()();
  IntColumn get taxRateBp => integer()();
  BoolColumn get taxInclusive => boolean()();
  IntColumn get taxAmount => integer()();
  IntColumn get total => integer()();
  IntColumn get received => integer()();
  IntColumn get changeAmount => integer()();
  TextColumn get status => text().withDefault(const Constant('completed'))();
  TextColumn get voidReason => text().nullable()();
  DateTimeColumn get voidedAt => dateTime().nullable()();

  /// Ongkir delivery yang dibayar toko (bukan pelanggan). Null = belum diisi.
  IntColumn get deliveryFee => integer().nullable()();
  TextColumn get deliveryCourier => text().nullable()();

  /// True bila ongkir ditagih ke pelanggan dan ikut dalam total (order baru). Order lama false.
  BoolColumn get deliveryFeeCharged =>
      boolean().withDefault(const Constant(false))();

  /// 'cash' (dari laci) | 'nontunai'.
  TextColumn get deliveryFeeSource =>
      text().withDefault(const Constant('cash'))();
}

/// Snapshot nama dan harga saat transaksi, bukan hanya product_id.
@TableIndex(
  name: 'idx_transaction_items_transaction_id',
  columns: {#transactionId},
)
@DataClassName('TransactionItemRow')
class TransactionItems extends Table with SyncColumns {
  TextColumn get transactionId => text().references(Transactions, #id)();
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get productName => text()();
  IntColumn get price => integer()();
  IntColumn get qty => integer()();
  IntColumn get lineTotal => integer()();

  /// Snapshot HPP saat checkout, seperti [price]. Edit HPP produk tidak mengubah item lama.
  IntColumn get hpp => integer().nullable()();

  /// Snapshot harga normal bila [price] adalah harga event; null = tanpa event.
  IntColumn get normalPrice => integer().nullable()();
}

@DataClassName('PriceEventRow')
class PriceEvents extends Table with SyncColumns {
  TextColumn get name => text()();
  DateTimeColumn get startAt => dateTime()();

  /// Null = sampai dikembalikan.
  DateTimeColumn get endAt => dateTime().nullable()();
}

/// Diganti utuh setiap simpan.
@TableIndex(name: 'idx_price_event_items_event_id', columns: {#eventId})
@DataClassName('PriceEventItemRow')
class PriceEventItems extends Table with SyncColumns {
  TextColumn get eventId => text().references(PriceEvents, #id)();
  TextColumn get productId => text().references(Products, #id)();
  IntColumn get price => integer()();
}

@TableIndex(name: 'idx_expenses_business_date', columns: {#businessDate})
@DataClassName('ExpenseRow')
class Expenses extends Table with SyncColumns {
  /// Tanggal lokal yyyy-MM-dd, selaras dengan filter laporan harian.
  TextColumn get businessDate => text()();
  TextColumn get category => text()();
  IntColumn get amount => integer()();
  TextColumn get paymentSource => text().withDefault(const Constant('cash'))();
  TextColumn get item => text().nullable()();
  TextColumn get note => text().nullable()();

  /// 'variable' | 'fixed'; bawaan mengikuti kategori.
  TextColumn get costType => text().withDefault(const Constant('fixed'))();
  TextColumn get consumableId => text().nullable()();
  IntColumn get qty => integer().withDefault(const Constant(1))();
  BoolColumn get isPlnBill => boolean().withDefault(const Constant(false))();
}

/// Catatan tambah/ubah/hapus data untuk pusat notifikasi. Waktu = created_at.
@DataClassName('ActivityRow')
class ActivityLog extends Table with SyncColumns {
  /// ActivityEntity.name.
  TextColumn get entity => text()();
  TextColumn get entityId => text()();

  /// ActivityAction.name.
  TextColumn get action => text()();
  TextColumn get title => text()();
  BoolColumn get seen => boolean().withDefault(const Constant(false))();
}

/// Pesan yang dibuka di WhatsApp dari app (struk atau pesan massal): riwayat kirim,
/// kirim ulang, dan daftar pelanggan untuk pesan massal.
@DataClassName('WhatsappMessageRow')
class WhatsappMessages extends Table with SyncColumns {
  /// Sudah dinormalisasi: 628…
  TextColumn get phone => text()();

  /// 'receipt' atau 'broadcast'.
  TextColumn get kind => text()();
  TextColumn get message => text()();
  TextColumn get transactionId =>
      text().nullable().references(Transactions, #id)();
  TextColumn get receiptNo => text().nullable()();
}
