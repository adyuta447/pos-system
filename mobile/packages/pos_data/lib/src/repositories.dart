import 'package:drift/drift.dart';
import 'package:pos_core/pos_core.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';

const _uuid = Uuid();

/// UUID v7: unik, dan urut waktu sehingga bisa dipakai untuk sorting.
String newId() => _uuid.v7();

/// Catat tambah/ubah/hapus untuk pusat notifikasi (dalam transaksi yang sama dengan datanya).
Future<void> _log(
  PosDatabase db,
  ActivityEntity entity,
  String entityId,
  ActivityAction action,
  String title,
) => db
    .into(db.activityLog)
    .insert(
      ActivityLogCompanion.insert(
        id: newId(),
        entity: entity.name,
        entityId: entityId,
        action: action.name,
        title: title,
        createdAt: Value(DateTime.now()),
      ),
    );

abstract interface class ActivityRepository {
  /// Terbaru dulu.
  Stream<List<ActivityView>> watchRecent({int limit = 30});
  Future<void> markAllSeen();

  /// Bersihkan semua catatan (soft delete).
  Future<void> clearAll();
}

class LocalActivityRepository implements ActivityRepository {
  LocalActivityRepository(this.db);
  final PosDatabase db;

  @override
  Stream<List<ActivityView>> watchRecent({int limit = 30}) {
    final q = db.select(db.activityLog)
      ..where((a) => a.deletedAt.isNull())
      // id UUID v7 berurutan waktu, jadi menyelesaikan waktu yang sama (detik).
      ..orderBy([(a) => OrderingTerm.desc(a.id)])
      ..limit(limit);
    return q.watch().map(
      (rows) => [
        for (final a in rows)
          ActivityView(
            id: a.id,
            entity: ActivityEntity.values.byName(a.entity),
            entityId: a.entityId,
            action: ActivityAction.values.byName(a.action),
            title: a.title,
            at: a.createdAt,
            seen: a.seen,
          ),
      ],
    );
  }

  @override
  Future<void> clearAll() =>
      (db.update(db.activityLog)..where((a) => a.deletedAt.isNull())).write(
        ActivityLogCompanion(deletedAt: Value(DateTime.now())),
      );

  @override
  Future<void> markAllSeen() =>
      (db.update(db.activityLog)..where((a) => a.seen.not())).write(
        const ActivityLogCompanion(seen: Value(true)),
      );
}

const _settingsId = 'default';
const _userId = 'default-user';

String _dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _parseDateKey(String k) {
  final p = k.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// Teks yang di-trim; kosong menjadi null.
String? _clean(String? v) {
  final t = v?.trim();
  return t == null || t.isEmpty ? null : t;
}

// ---------------------------------------------------------------------------
// Interfaces: satu-satunya titik yang diganti saat sumber data pindah ke API.
// ---------------------------------------------------------------------------

abstract interface class SettingsRepository {
  Stream<StoreSettings> watch();
  Future<StoreSettings> get();
  Future<void> save(StoreSettings settings);
}

abstract interface class CatalogRepository {
  Stream<List<CategoryView>> watchCategories();

  Stream<List<SubcategoryView>> watchSubcategories();

  /// Nama unik (tanpa beda huruf) dalam satu [categoryId]. Throws
  /// [DuplicateNameException]. Returns id.
  Future<String> saveSubcategory({
    String? id,
    required String categoryId,
    required String name,
    bool active = true,
  });

  /// Semua produk yang belum dihapus (aktif dan nonaktif), urut nama.
  Stream<List<ProductView>> watchProducts();

  /// Throws [DuplicateNameException]. Returns id.
  Future<String> saveCategory({
    String? id,
    required String name,
    bool active = true,
  });

  /// Produk baru: [ProductView.stock] menjadi stok awal (tercatat di log mutasi).
  /// Edit: stok tidak diubah di sini, pakai [adjustStock]. Throws [DuplicateNameException].
  Future<String> saveProduct(ProductView product, {required bool isNew});

  Future<void> setProductActive(String id, bool active);

  /// Hanya untuk produk tanpa riwayat transaksi; selain itu throws [StateError].
  Future<void> deleteProduct(String id);

  Future<void> adjustStock(
    String productId, {
    required int newStock,
    required StockMovementType reason,
    String? note,
  });

  Stream<List<StockMovementView>> watchMovements(String productId);

  /// Gas, minyak, dan listrik alat yang belum dihapus, urut nama.
  Stream<List<ConsumableView>> watchConsumables();

  /// Simpan (id kosong = baru). HPP semua produk yang memakainya dihitung ulang.
  /// Throws [DuplicateNameException] dan [ArgumentError]. Returns id.
  Future<String> saveConsumable(ConsumableView consumable);

  /// Soft-delete beserta tautannya ke produk; HPP produk terkait dihitung ulang.
  Future<void> deleteConsumable(String id);

  /// Porsi nyata per unit (tabung, jerigen) dari porsi terjual (berbobot) di antara pembelian
  /// yang tercatat di Pengeluaran, [lastUnits] pembelian terakhir. Null bila < 2 pembelian.
  Future<({int portions, int units})?> measuredPortionsPerUnit(
    String consumableId, {
    int lastUnits = 4,
  });

  Stream<ProductCost> watchProductCost(String productId);

  /// Ganti seluruh susunan HPP produk lalu hitung ulang `products.hpp`.
  /// Susunan kosong = HPP belum diatur (null). Throws [ArgumentError] untuk angka minus.
  Future<void> saveProductCost(ProductCost cost);
}

abstract interface class PriceEventRepository {
  /// Event yang belum dihapus (aktif, terjadwal, dan selesai), terbaru dulu.
  Stream<List<PriceEventRule>> watch();

  /// [prices] = productId -> harga final; mengganti seluruh daftar menu event.
  /// Throws [ArgumentError] untuk nama kosong, daftar kosong, harga minus, atau
  /// [endAt] yang tidak sesudah [startAt]. Returns id.
  Future<String> save({
    String? id,
    required String name,
    required DateTime startAt,
    DateTime? endAt,
    required Map<String, int> prices,
  });

  /// "Kembalikan ke harga normal": event selesai sekarang, tetap ada di riwayat.
  Future<void> endNow(String id);

  /// Soft delete.
  Future<void> delete(String id);
}

abstract interface class WhatsappRepository {
  /// Dicatat setelah WhatsApp berhasil dibuka (app tidak tahu apakah pesan benar-benar dikirim).
  Future<void> log({
    required String phone,
    required WhatsappKind kind,
    required String message,
    String? transactionId,
    String? receiptNo,
  });

  /// Tautkan transaksi ke pesan terakhir ke [phone] yang belum punya transaksi (QRIS dikirim
  /// sebelum lunas), supaya invoicenya bisa dikirim dari riwayat.
  Future<void> linkReceipt({
    required String phone,
    required String transactionId,
    required String receiptNo,
  });

  /// Terbaru dulu.
  Stream<List<WhatsappMessageView>> watch();
}

abstract interface class TransactionRepository {
  /// Atomik: transaksi, item, pengurangan stok, dan log mutasi tersimpan semua atau
  /// tidak sama sekali. Throws [OutOfStockException] (rollback) dan [ArgumentError].
  Future<TransactionView> checkout(
    Cart cart,
    PaymentMethod method, {
    int? received,
  });

  /// Transaksi tanggal [day], atau [day] sampai [until] (inklusif) bila [until] diisi.
  Stream<List<TransactionView>> watchByDate(DateTime day, {DateTime? until});

  /// Stok dikembalikan; transaksi tetap tersimpan dengan status void.
  Future<void> voidTransaction(String id, String reason);

  /// Isi atau ubah ongkir delivery setelah checkout. [fee] null = belum diisi.
  /// Throws [StateError] untuk transaksi void atau bukan delivery, [ArgumentError] bila minus.
  Future<void> setDelivery(String id, {int? fee, String? courier});

  /// Nominal ongkir berbeda yang terakhir dipakai, terbaru dulu (chip cepat).
  Future<List<int>> recentDeliveryFees({int limit = 5});
}

abstract interface class ExpenseRepository {
  Stream<List<ExpenseView>> watchByDate(DateTime day, {DateTime? until});

  /// Daftar nama item yang pernah diinput pada [category], urut dari yang terbaru.
  Future<List<String>> recentItemsByCategory(String category, {int limit = 12});

  /// [costType] null = bawaan kategori. Pembelian yang ditautkan ke [consumableId], bila itu
  /// pembelian terbaru bahan tersebut, memperbarui harga terakhirnya = nominal / [qty].
  Future<String> save({
    String? id,
    required String category,
    required int amount,
    required ExpensePaymentSource source,
    required DateTime date,
    String? item,
    String? note,
    CostType? costType,
    String? consumableId,
    int qty = 1,
    bool isPlnBill = false,
  });

  /// Soft-delete agar tetap siap sinkronisasi di v1.0.
  Future<void> delete(String id);
}

abstract interface class BepRepository {
  /// Laporan BEP bulan yang memuat [month].
  Future<BepReport> monthReport(DateTime month);

  /// Laporan untuk rentang [start]..[end] (inklusif).
  Future<BepReport> periodReport(DateTime start, DateTime end);

  /// Sama dengan [periodReport], dihitung ulang setiap data terkait berubah.
  Stream<BepReport> watchPeriodReport(DateTime start, DateTime end);

  /// Aksi sekali jalan oleh pemilik: item terjual yang belum punya snapshot HPP diberi HPP
  /// produk saat ini. Snapshot yang sudah ada tidak pernah diubah. Returns jumlah item.
  Future<int> applyCurrentHppToUnsnapshotted();
}

// ---------------------------------------------------------------------------
// Implementasi lokal (Drift / SQLite).
// ---------------------------------------------------------------------------

ConsumableView _consumable(ConsumableRow r) => ConsumableView(
  id: r.id,
  name: r.name,
  kind: ConsumableKind.fromDb(r.kind),
  unitLabel: r.unitLabel,
  lastPrice: r.lastPrice,
  portionsPerUnit: r.portionsPerUnit,
  watt: r.watt,
  cookMinutes: r.cookMinutes,
  warmWatt: r.warmWatt,
  warmMinutes: r.warmMinutes,
  portionsPerCook: r.portionsPerCook,
  includedInRent: r.includedInRent,
  monthlyQuota: r.monthlyQuota,
);

Future<int> _tariff(PosDatabase db) async {
  final s = await (db.select(
    db.storeSettingsTable,
  )..where((t) => t.id.equals(_settingsId))).getSingleOrNull();
  return s?.plnTariffSen ?? defaultPlnTariffSen;
}

Future<Map<String, ConsumableView>> _activeConsumables(PosDatabase db) async =>
    {
      for (final r in await (db.select(
        db.consumables,
      )..where((c) => c.deletedAt.isNull())).get())
        r.id: _consumable(r),
    };

/// Susunan HPP per produk (hanya baris yang belum dihapus).
Future<Map<String, ProductCost>> _loadCosts(
  PosDatabase db, {
  List<String>? productIds,
}) async {
  final cq = db.select(db.productCostComponents)
    ..where((c) => c.deletedAt.isNull())
    ..orderBy([(c) => OrderingTerm.asc(c.id)]);
  final lq = db.select(db.productConsumables)
    ..where((l) => l.deletedAt.isNull())
    ..orderBy([(l) => OrderingTerm.asc(l.id)]);
  if (productIds != null) {
    cq.where((c) => c.productId.isIn(productIds));
    lq.where((l) => l.productId.isIn(productIds));
  }
  final direct = <String, List<DirectCost>>{};
  final links = <String, List<ConsumableLink>>{};
  for (final c in await cq.get()) {
    (direct[c.productId] ??= []).add(
      DirectCost(name: c.name, costPerPortion: c.costPerPortion),
    );
  }
  for (final l in await lq.get()) {
    (links[l.productId] ??= []).add(
      ConsumableLink(consumableId: l.consumableId, weight: l.weight),
    );
  }
  return {
    for (final id in {...direct.keys, ...links.keys})
      id: ProductCost(
        productId: id,
        direct: direct[id] ?? const [],
        consumables: links[id] ?? const [],
      ),
  };
}

/// Hitung ulang cache `products.hpp`. [productIds] null = semua produk.
Future<void> _recomputeHpp(PosDatabase db, {List<String>? productIds}) async {
  if (productIds != null && productIds.isEmpty) return;
  final tariff = await _tariff(db);
  final consumables = await _activeConsumables(db);
  final costs = await _loadCosts(db, productIds: productIds);
  final pq = db.select(db.products)..where((p) => p.deletedAt.isNull());
  if (productIds != null) pq.where((p) => p.id.isIn(productIds));
  final now = DateTime.now();
  for (final p in await pq.get()) {
    final hpp = costs[p.id]?.hpp(consumables, tariffSenPerKwh: tariff);
    if (hpp == p.hpp) continue;
    await (db.update(db.products)..where((t) => t.id.equals(p.id))).write(
      ProductsCompanion(hpp: Value(hpp), updatedAt: Value(now)),
    );
  }
}

/// v18: listrik alat tidak lagi dihitung per porsi (seluruh tagihan PLN jadi biaya bulanan).
/// Barisnya hanya ditandai terhapus, lalu modal produk yang memakainya dihitung ulang.
Future<void> retireAppliances(PosDatabase db) async {
  final rows =
      await (db.select(db.consumables)..where(
            (c) =>
                c.kind.equals(ConsumableKind.appliance.dbValue) &
                c.deletedAt.isNull(),
          ))
          .get();
  if (rows.isEmpty) return;
  final ids = [for (final r in rows) r.id];
  final affected = {
    for (final id in ids) ...await _productsUsing(db, id),
  }.toList();
  final now = DateTime.now();
  await (db.update(db.consumables)..where((c) => c.id.isIn(ids))).write(
    ConsumablesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
  );
  await (db.update(
    db.productConsumables,
  )..where((l) => l.consumableId.isIn(ids) & l.deletedAt.isNull())).write(
    ProductConsumablesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
  );
  await _recomputeHpp(db, productIds: affected);
}

/// Produk yang memakai bahan [consumableId].
Future<List<String>> _productsUsing(PosDatabase db, String consumableId) async {
  final rows =
      await (db.select(db.productConsumables)..where(
            (l) => l.consumableId.equals(consumableId) & l.deletedAt.isNull(),
          ))
          .get();
  return {for (final r in rows) r.productId}.toList();
}

class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this.db);
  final PosDatabase db;

  @override
  Stream<StoreSettings> watch() => _query().watch().map(_first);

  @override
  Future<StoreSettings> get() => _query().get().then(_first);

  JoinedSelectStatement<HasResultSet, dynamic> _query() =>
      db.select(db.storeSettingsTable).join([
        leftOuterJoin(db.users, db.users.id.equals(_userId)),
      ])..where(db.storeSettingsTable.id.equals(_settingsId));

  StoreSettings _first(List<TypedResult> rows) {
    if (rows.isEmpty) return const StoreSettings();
    final s = rows.first.readTable(db.storeSettingsTable);
    final u = rows.first.readTableOrNull(db.users);
    return StoreSettings(
      setupDone: s.setupDone,
      storeName: s.storeName,
      address: s.address,
      phone: s.phone,
      receiptHeader: s.receiptHeader,
      receiptFooter: s.receiptFooter,
      logoPath: s.logoPath,
      receiptPrefix: s.receiptPrefix,
      dailyReset: s.dailyReset,
      tax: TaxSettings(
        enabled: s.taxEnabled,
        name: s.taxName,
        rateBp: s.taxRateBp,
        inclusive: s.taxInclusive,
      ),
      paper: PaperWidth.values.byName(s.paper),
      printerAddress: s.printerAddress,
      printerName: s.printerName,
      userName: u?.name ?? const StoreSettings().userName,
      userPhotoPath: u?.photoPath,
      plnTariffSen: s.plnTariffSen,
      workDaysPerWeek: s.workDaysPerWeek,
      closedDates: [
        for (final d in s.closedDates.split('\n'))
          if (DateTime.tryParse(d) case final date?) date,
      ],
      brandColor: s.brandColor,
      colorScheme: s.colorScheme,
      qrisImagePath: s.qrisImagePath,
      customCouriers: [
        for (final c in s.customCouriers.split('\n'))
          if (c.isNotEmpty) c,
      ],
      showSavings: s.showSavings,
    );
  }

  @override
  Future<void> save(StoreSettings s) => db.transaction(() async {
    if (s.plnTariffSen < 0 || s.workDaysPerWeek < 5 || s.workDaysPerWeek > 7) {
      throw ArgumentError('Tarif listrik tidak boleh minus, hari kerja 5–7');
    }
    final now = DateTime.now();
    final tariffChanged = await _tariff(db) != s.plnTariffSen;
    await db
        .into(db.storeSettingsTable)
        .insertOnConflictUpdate(
          StoreSettingsTableCompanion.insert(
            id: _settingsId,
            setupDone: Value(s.setupDone),
            storeName: Value(s.storeName.trim()),
            address: Value(s.address.trim()),
            phone: Value(s.phone.trim()),
            receiptHeader: Value(s.receiptHeader.trim()),
            receiptFooter: Value(s.receiptFooter.trim()),
            logoPath: Value(s.logoPath),
            receiptPrefix: Value(s.receiptPrefix.trim()),
            dailyReset: Value(s.dailyReset),
            taxEnabled: Value(s.tax.enabled),
            taxName: Value(s.tax.name.trim()),
            taxRateBp: Value(s.tax.rateBp),
            taxInclusive: Value(s.tax.inclusive),
            paper: Value(s.paper.name),
            printerAddress: Value(s.printerAddress),
            printerName: Value(s.printerName),
            plnTariffSen: Value(s.plnTariffSen),
            workDaysPerWeek: Value(s.workDaysPerWeek),
            closedDates: Value(
              ({for (final d in s.closedDates) dateOnly(d)}.toList()..sort())
                  .map((d) => d.toIso8601String().substring(0, 10))
                  .join('\n'),
            ),
            brandColor: Value(s.brandColor),
            colorScheme: Value(s.colorScheme),
            qrisImagePath: Value(s.qrisImagePath),
            customCouriers: Value(s.customCouriers.join('\n')),
            showSavings: Value(s.showSavings),
            updatedAt: Value(now),
          ),
        );
    await db
        .into(db.users)
        .insertOnConflictUpdate(
          UsersCompanion.insert(
            id: _userId,
            name: s.userName.trim(),
            photoPath: Value(s.userPhotoPath),
            updatedAt: Value(now),
          ),
        );
    await _log(
      db,
      ActivityEntity.settings,
      _settingsId,
      ActivityAction.updated,
      'Pengaturan toko',
    );
    // Listrik alat mengikuti tarif: HPP produk yang memakainya ikut berubah.
    if (tariffChanged) await _recomputeHpp(db);
  });
}

class LocalCatalogRepository implements CatalogRepository {
  LocalCatalogRepository(this.db);
  final PosDatabase db;

  @override
  Stream<List<CategoryView>> watchCategories() {
    final q = db.select(db.categories)
      ..where((c) => c.deletedAt.isNull())
      ..orderBy([(c) => OrderingTerm.asc(c.id)]);
    return q.watch().map(
      (rows) => [
        for (final c in rows)
          CategoryView(id: c.id, name: c.name, active: c.active),
      ],
    );
  }

  @override
  Stream<List<ProductView>> watchProducts() {
    final p = db.products;
    final hasSales = existsQuery(
      db.select(db.transactionItems)..where((t) => t.productId.equalsExp(p.id)),
    );
    final q =
        db.select(p).join([
            innerJoin(db.categories, db.categories.id.equalsExp(p.categoryId)),
            leftOuterJoin(
              db.subcategories,
              db.subcategories.id.equalsExp(p.subcategoryId),
            ),
          ])
          ..addColumns([hasSales])
          ..where(p.deletedAt.isNull())
          ..orderBy([OrderingTerm.asc(p.name.lower())]);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          _product(
            r.readTable(p),
            r.readTable(db.categories).name,
            r.read(hasSales) ?? false,
            subcategoryName: r.readTableOrNull(db.subcategories)?.name ?? '',
          ),
      ],
    );
  }

  ProductView _product(
    ProductRow r,
    String categoryName,
    bool hasSales, {
    String subcategoryName = '',
  }) => ProductView(
    id: r.id,
    name: r.name,
    price: r.price,
    categoryId: r.categoryId,
    categoryName: categoryName,
    subcategoryId: r.subcategoryId,
    subcategoryName: subcategoryName,
    sku: r.sku,
    photoPath: r.photoPath,
    stock: r.stock,
    minStock: r.minStock,
    active: r.active,
    hasSales: hasSales,
    hpp: r.hpp,
    updatedAt: r.updatedAt,
  );

  Future<bool> _taken<T extends Table, R>(
    TableInfo<T, R> table,
    GeneratedColumn<String> idCol,
    GeneratedColumn<String> nameCol,
    GeneratedColumn<DateTime> deletedCol,
    String name,
    String? except,
  ) async {
    final q = db.selectOnly(table)
      ..addColumns([idCol])
      ..where(
        nameCol.lower().equals(name.trim().toLowerCase()) & deletedCol.isNull(),
      );
    if (except != null) q.where(idCol.equals(except).not());
    return (await q.get()).isNotEmpty;
  }

  @override
  Stream<List<SubcategoryView>> watchSubcategories() {
    final q = db.select(db.subcategories)
      ..where((s) => s.deletedAt.isNull())
      ..orderBy([(s) => OrderingTerm.asc(s.id)]);
    return q.watch().map(
      (rows) => [
        for (final s in rows)
          SubcategoryView(
            id: s.id,
            categoryId: s.categoryId,
            name: s.name,
            active: s.active,
          ),
      ],
    );
  }

  @override
  Future<String> saveSubcategory({
    String? id,
    required String categoryId,
    required String name,
    bool active = true,
  }) => db.transaction(() async {
    final s = db.subcategories;
    final dup = db.selectOnly(s)
      ..addColumns([s.id])
      ..where(
        s.categoryId.equals(categoryId) &
            s.name.lower().equals(name.trim().toLowerCase()) &
            s.deletedAt.isNull(),
      );
    if (id != null) dup.where(s.id.equals(id).not());
    if ((await dup.get()).isNotEmpty) {
      throw DuplicateNameException(name.trim());
    }
    final key = id ?? newId();
    await db
        .into(s)
        .insertOnConflictUpdate(
          SubcategoriesCompanion.insert(
            id: key,
            categoryId: categoryId,
            name: name.trim(),
            active: Value(active),
            updatedAt: Value(DateTime.now()),
          ),
        );
    await _log(
      db,
      ActivityEntity.subcategory,
      key,
      id == null ? ActivityAction.created : ActivityAction.updated,
      name.trim(),
    );
    return key;
  });

  /// [subcategoryId] hanya sah bila milik [categoryId]; selain itu null.
  Future<String?> _validSubcategory(
    String? subcategoryId,
    String categoryId,
  ) async {
    if (subcategoryId == null) return null;
    final s = db.subcategories;
    final row =
        await (db.select(s)..where(
              (t) =>
                  t.id.equals(subcategoryId) &
                  t.categoryId.equals(categoryId) &
                  t.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    return row?.id;
  }

  @override
  Future<String> saveCategory({
    String? id,
    required String name,
    bool active = true,
  }) => db.transaction(() async {
    final c = db.categories;
    if (await _taken(c, c.id, c.name, c.deletedAt, name, id)) {
      throw DuplicateNameException(name.trim());
    }
    final now = DateTime.now();
    final key = id ?? newId();
    await db
        .into(c)
        .insertOnConflictUpdate(
          CategoriesCompanion.insert(
            id: key,
            name: name.trim(),
            active: Value(active),
            updatedAt: Value(now),
          ),
        );
    await _log(
      db,
      ActivityEntity.category,
      key,
      id == null ? ActivityAction.created : ActivityAction.updated,
      name.trim(),
    );
    return key;
  });

  @override
  Future<String> saveProduct(ProductView product, {required bool isNew}) =>
      db.transaction(() async {
        final p = db.products;
        if (await _taken(
          p,
          p.id,
          p.name,
          p.deletedAt,
          product.name,
          isNew ? null : product.id,
        )) {
          throw DuplicateNameException(product.name.trim());
        }
        if (product.price <= 0 || product.stock < 0 || product.minStock < 0) {
          throw ArgumentError(
            'Harga harus > 0, stok dan batas minimum tidak boleh minus',
          );
        }
        final now = DateTime.now();
        final sku = product.sku?.trim();
        final subId = await _validSubcategory(
          product.subcategoryId,
          product.categoryId,
        );
        if (!isNew) {
          await (db.update(p)..where((t) => t.id.equals(product.id))).write(
            ProductsCompanion(
              categoryId: Value(product.categoryId),
              subcategoryId: Value(subId),
              name: Value(product.name.trim()),
              sku: Value(sku == null || sku.isEmpty ? null : sku),
              price: Value(product.price),
              minStock: Value(product.minStock),
              photoPath: Value(product.photoPath),
              active: Value(product.active),
              updatedAt: Value(now),
            ),
          );
          await _log(
            db,
            ActivityEntity.product,
            product.id,
            ActivityAction.updated,
            product.name.trim(),
          );
          return product.id;
        }
        final id = newId();
        await db
            .into(p)
            .insert(
              ProductsCompanion.insert(
                id: id,
                categoryId: product.categoryId,
                subcategoryId: Value(subId),
                name: product.name.trim(),
                sku: Value(sku == null || sku.isEmpty ? null : sku),
                price: product.price,
                stock: Value(product.stock),
                minStock: Value(product.minStock),
                photoPath: Value(product.photoPath),
                active: Value(product.active),
              ),
            );
        await _movement(
          id,
          StockMovementType.initial,
          product.stock,
          product.stock,
        );
        await _log(
          db,
          ActivityEntity.product,
          id,
          ActivityAction.created,
          product.name.trim(),
        );
        return id;
      });

  Future<void> _movement(
    String productId,
    StockMovementType type,
    int change,
    int after, {
    String? note,
    String? transactionId,
  }) => db
      .into(db.stockMovements)
      .insert(
        StockMovementsCompanion.insert(
          id: newId(),
          productId: productId,
          type: type.name,
          qtyChange: change,
          stockAfter: after,
          note: Value(note),
          transactionId: Value(transactionId),
        ),
      );

  @override
  Future<void> setProductActive(
    String id,
    bool active,
  ) => db.transaction(() async {
    await (db.update(db.products)..where((t) => t.id.equals(id))).write(
      ProductsCompanion(
        active: Value(active),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await _log(
      db,
      ActivityEntity.product,
      id,
      ActivityAction.updated,
      '${await _productName(id)} (${active ? 'diaktifkan' : 'dinonaktifkan'})',
    );
  });

  Future<String> _productName(String id) async =>
      (await (db.select(
        db.products,
      )..where((t) => t.id.equals(id))).getSingleOrNull())?.name ??
      '';

  @override
  Future<void> deleteProduct(String id) => db.transaction(() async {
    final sold =
        await (db.select(db.transactionItems)
              ..where((t) => t.productId.equals(id))
              ..limit(1))
            .getSingleOrNull();
    if (sold != null) {
      throw StateError(
        'Produk dengan riwayat transaksi hanya bisa dinonaktifkan',
      );
    }
    final now = DateTime.now();
    final name = await _productName(id);
    await (db.update(db.products)..where((t) => t.id.equals(id))).write(
      ProductsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    await _log(db, ActivityEntity.product, id, ActivityAction.deleted, name);
  });

  @override
  Future<void> adjustStock(
    String productId, {
    required int newStock,
    required StockMovementType reason,
    String? note,
  }) => db.transaction(() async {
    if (newStock < 0) throw ArgumentError('Stok tidak boleh minus');
    final row = await (db.select(
      db.products,
    )..where((t) => t.id.equals(productId))).getSingle();
    final change = newStock - row.stock;
    if (change == 0) return;
    await (db.update(db.products)..where((t) => t.id.equals(productId))).write(
      ProductsCompanion(
        stock: Value(newStock),
        updatedAt: Value(DateTime.now()),
      ),
    );
    final trimmed = note?.trim();
    await _movement(
      productId,
      reason,
      change,
      newStock,
      note: trimmed == null || trimmed.isEmpty ? null : trimmed,
    );
    await _log(
      db,
      ActivityEntity.product,
      productId,
      ActivityAction.updated,
      '${row.name} (stok $newStock)',
    );
  });

  @override
  Stream<List<StockMovementView>> watchMovements(String productId) {
    final q = db.select(db.stockMovements)
      ..where((m) => m.productId.equals(productId))
      ..orderBy([(m) => OrderingTerm.desc(m.id)]);
    return q.watch().map(
      (rows) => [
        for (final m in rows)
          StockMovementView(
            id: m.id,
            productId: m.productId,
            type: StockMovementType.values.byName(m.type),
            qtyChange: m.qtyChange,
            stockAfter: m.stockAfter,
            createdAt: m.createdAt,
            note: m.note,
          ),
      ],
    );
  }

  @override
  Stream<List<ConsumableView>> watchConsumables() {
    final q = db.select(db.consumables)
      ..where((c) => c.deletedAt.isNull())
      ..orderBy([(c) => OrderingTerm.asc(c.name.lower())]);
    return q.watch().map((rows) => [for (final r in rows) _consumable(r)]);
  }

  @override
  Future<String> saveConsumable(ConsumableView c) => db.transaction(() async {
    final name = c.name.trim();
    if (name.isEmpty) throw ArgumentError('Nama wajib diisi');
    final numbers = [
      c.lastPrice,
      c.portionsPerUnit ?? 0,
      c.watt ?? 0,
      c.cookMinutes ?? 0,
      c.warmWatt,
      c.warmMinutes,
      c.portionsPerCook ?? 0,
      c.monthlyQuota ?? 0,
    ];
    if (numbers.any((v) => v < 0)) {
      throw ArgumentError('Angka tidak boleh minus');
    }
    final t = db.consumables;
    if (await _taken(
      t,
      t.id,
      t.name,
      t.deletedAt,
      name,
      c.id.isEmpty ? null : c.id,
    )) {
      throw DuplicateNameException(name);
    }
    final id = c.id.isEmpty ? newId() : c.id;
    final isYield = c.kind.purchased;
    // Hanya gas/minyak dan listrik alat yang bisa termasuk sewa.
    final inRent = c.includedInRent && c.kind != ConsumableKind.ingredient;
    await db
        .into(t)
        .insertOnConflictUpdate(
          ConsumablesCompanion.insert(
            id: id,
            name: name,
            kind: c.kind.dbValue,
            unitLabel: Value(c.unitLabel.trim()),
            lastPrice: Value(isYield ? c.lastPrice : 0),
            portionsPerUnit: Value(isYield ? c.portionsPerUnit : null),
            watt: Value(isYield ? null : c.watt),
            cookMinutes: Value(isYield ? null : c.cookMinutes),
            warmWatt: Value(isYield ? 0 : c.warmWatt),
            warmMinutes: Value(isYield ? 0 : c.warmMinutes),
            portionsPerCook: Value(isYield ? null : c.portionsPerCook),
            includedInRent: Value(inRent),
            monthlyQuota: Value(inRent ? c.monthlyQuota : null),
            updatedAt: Value(DateTime.now()),
          ),
        );
    await _recomputeHpp(db, productIds: await _productsUsing(db, id));
    await _log(
      db,
      ActivityEntity.consumable,
      id,
      c.id.isEmpty ? ActivityAction.created : ActivityAction.updated,
      name,
    );
    return id;
  });

  @override
  Future<void> deleteConsumable(String id) => db.transaction(() async {
    final now = DateTime.now();
    final affected = await _productsUsing(db, id);
    final name =
        (await (db.select(
          db.consumables,
        )..where((t) => t.id.equals(id))).getSingleOrNull())?.name ??
        '';
    await (db.update(db.consumables)..where((t) => t.id.equals(id))).write(
      ConsumablesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    await (db.update(
      db.productConsumables,
    )..where((l) => l.consumableId.equals(id) & l.deletedAt.isNull())).write(
      ProductConsumablesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    await _recomputeHpp(db, productIds: affected);
    await _log(db, ActivityEntity.consumable, id, ActivityAction.deleted, name);
  });

  @override
  Future<({int portions, int units})?> measuredPortionsPerUnit(
    String consumableId, {
    int lastUnits = 4,
  }) async {
    final purchases =
        await (db.select(db.expenses)
              ..where(
                (e) =>
                    e.consumableId.equals(consumableId) & e.deletedAt.isNull(),
              )
              ..orderBy([
                (e) => OrderingTerm.desc(e.businessDate),
                (e) => OrderingTerm.desc(e.id),
              ])
              ..limit(lastUnits + 1))
            .get();
    if (purchases.length < 2) return null;
    // Unit yang sudah habis = semua pembelian di jendela kecuali yang terbaru (baru dibuka).
    // shortcut: granularitas tanggal, bukan jam; pembelian dan penjualan di hari yang sama
    // masuk ke unit yang baru. Cukup untuk rata-rata beberapa unit.
    final from = purchases.last.businessDate;
    final to = purchases.first.businessDate;
    final units = purchases.skip(1).fold(0, (s, e) => s + e.qty);
    final weights = {
      for (final l
          in await (db.select(db.productConsumables)..where(
                (l) =>
                    l.consumableId.equals(consumableId) & l.deletedAt.isNull(),
              ))
              .get())
        l.productId: l.weight,
    };
    final t = db.transactions;
    final i = db.transactionItems;
    final rows =
        await (db.select(i).join([
              innerJoin(t, t.id.equalsExp(i.transactionId)),
            ])..where(
              t.businessDate.isBiggerOrEqualValue(from) &
                  t.businessDate.isSmallerThanValue(to) &
                  t.status.equals('void').not() &
                  i.productId.isIn(weights.keys),
            ))
            .get();
    final portions = rows.fold(0, (s, r) {
      final item = r.readTable(i);
      return s + item.qty * weights[item.productId]!;
    });
    final perUnit = suggestedPortionsPerUnit(
      unitsPurchased: units,
      weightedPortionsSold: portions,
    );
    return perUnit == null || portions == 0
        ? null
        : (portions: perUnit, units: units);
  }

  @override
  Stream<ProductCost> watchProductCost(String productId) async* {
    Future<ProductCost> load() async =>
        (await _loadCosts(db, productIds: [productId]))[productId] ??
        ProductCost(productId: productId);
    yield await load();
    final tables = <TableInfo>[db.productCostComponents, db.productConsumables];
    await for (final _ in db.tableUpdates(
      TableUpdateQuery.onAllTables(tables),
    )) {
      yield await load();
    }
  }

  @override
  Future<void> saveProductCost(ProductCost cost) => db.transaction(() async {
    if (cost.direct.any((d) => d.costPerPortion < 0 || d.name.trim().isEmpty)) {
      throw ArgumentError(
        'Komponen wajib bernama dan biayanya tidak boleh minus',
      );
    }
    if (cost.consumables.any((l) => l.weight < 1)) {
      throw ArgumentError('Bobot pemakaian minimal 1');
    }
    final now = DateTime.now();
    final pid = cost.productId;
    await (db.update(
      db.productCostComponents,
    )..where((t) => t.productId.equals(pid) & t.deletedAt.isNull())).write(
      ProductCostComponentsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await (db.update(
      db.productConsumables,
    )..where((t) => t.productId.equals(pid) & t.deletedAt.isNull())).write(
      ProductConsumablesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    for (final d in cost.direct) {
      await db
          .into(db.productCostComponents)
          .insert(
            ProductCostComponentsCompanion.insert(
              id: newId(),
              productId: pid,
              name: d.name.trim(),
              costPerPortion: d.costPerPortion,
            ),
          );
    }
    // Satu bahan sekali per produk: bobot digabung bila dipilih dua kali.
    final weights = <String, int>{};
    for (final l in cost.consumables) {
      weights[l.consumableId] = (weights[l.consumableId] ?? 0) + l.weight;
    }
    for (final MapEntry(:key, :value) in weights.entries) {
      await db
          .into(db.productConsumables)
          .insert(
            ProductConsumablesCompanion.insert(
              id: newId(),
              productId: pid,
              consumableId: key,
              weight: Value(value),
            ),
          );
    }
    await _recomputeHpp(db, productIds: [pid]);
    await _log(
      db,
      ActivityEntity.product,
      pid,
      ActivityAction.updated,
      '${await _productName(pid)} (modal)',
    );
  });
}

class LocalTransactionRepository implements TransactionRepository {
  LocalTransactionRepository(this.db);
  final PosDatabase db;

  @override
  Future<TransactionView> checkout(
    Cart cart,
    PaymentMethod method, {
    int? received,
  }) {
    if (cart.isEmpty) throw ArgumentError('Keranjang kosong');
    final totals = cart.totals;
    final grand = cart.total; // sudah termasuk ongkir
    final paid = method == PaymentMethod.cash ? (received ?? 0) : grand;
    if (paid < grand) throw ArgumentError('Uang diterima kurang dari total');
    final delivery = cart.orderType == deliveryOrderType;
    if ((cart.discount?.value ?? 0) < 0) {
      throw ArgumentError('Diskon tidak boleh minus');
    }
    if ((cart.deliveryFee ?? 0) < 0) {
      throw ArgumentError('Ongkir tidak boleh minus');
    }
    if (delivery && (cart.deliveryCourier ?? '').trim().isEmpty) {
      throw ArgumentError('Pilih kurir untuk pesanan delivery');
    }
    if (delivery && cart.deliveryFee == null) {
      throw ArgumentError('Isi ongkir untuk pesanan delivery');
    }

    return db.transaction(() async {
      final now = DateTime.now();
      final id = newId();
      final receiptNo = await _nextReceiptNo(now);
      final rateBp = cart.tax.enabled ? cart.tax.rateBp : 0;
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: id,
              receiptNo: receiptNo,
              businessDate: _dateKey(now),
              orderType: Value(cart.orderType),
              paymentMethod: method.dbValue,
              subtotal: cart.subtotal,
              discount: Value(cart.discountAmount),
              taxName: cart.tax.name,
              taxRateBp: rateBp,
              taxInclusive: cart.tax.inclusive,
              taxAmount: totals.tax,
              total: grand,
              received: paid,
              changeAmount: paid - grand,
              deliveryFee: Value(delivery ? cart.deliveryFee : null),
              deliveryCourier: Value(delivery ? cart.deliveryCourier : null),
              deliveryFeeCharged: Value(delivery),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      final p = db.products;
      final hpps = <String, int?>{};
      for (final item in cart.items) {
        // Snapshot HPP seperti harga: edit HPP nanti tidak mengubah item ini.
        final hpp =
            await (db.selectOnly(p)
                  ..addColumns([p.hpp])
                  ..where(p.id.equals(item.productId)))
                .map((r) => r.read(p.hpp))
                .getSingleOrNull();
        hpps[item.productId] = hpp;
        await db
            .into(db.transactionItems)
            .insert(
              TransactionItemsCompanion.insert(
                id: newId(),
                transactionId: id,
                productId: item.productId,
                productName: item.name,
                price: item.price,
                qty: item.qty,
                lineTotal: item.lineTotal,
                hpp: Value(hpp),
                normalPrice: Value(item.normalPrice),
              ),
            );
        final updated =
            await (db.update(p)..where(
                  (t) =>
                      t.id.equals(item.productId) &
                      t.stock.isBiggerOrEqualValue(item.qty) &
                      t.active.equals(true) &
                      t.deletedAt.isNull(),
                ))
                .write(
                  ProductsCompanion.custom(
                    stock: p.stock - Variable(item.qty),
                    updatedAt: Variable(now),
                  ),
                );
        if (updated == 0) throw OutOfStockException(item.productId);
        await _movement(item.productId, StockMovementType.sale, -item.qty, id);
      }
      await _log(
        db,
        ActivityEntity.sale,
        id,
        ActivityAction.created,
        '$receiptNo (${formatRupiah(grand)})',
      );
      return TransactionView(
        id: id,
        receiptNo: receiptNo,
        createdAt: now,
        method: method,
        orderType: cart.orderType,
        items: [
          for (final i in cart.items)
            TransactionItemView(
              productId: i.productId,
              name: i.name,
              price: i.price,
              qty: i.qty,
              hpp: hpps[i.productId],
              normalPrice: i.normalPrice,
            ),
        ],
        subtotal: cart.subtotal,
        discount: cart.discountAmount,
        taxName: cart.tax.name,
        taxRateBp: rateBp,
        taxInclusive: cart.tax.inclusive,
        taxAmount: totals.tax,
        total: grand,
        received: paid,
        deliveryFee: delivery ? cart.deliveryFee : null,
        deliveryCourier: delivery ? cart.deliveryCourier : null,
        deliveryFeeCharged: delivery,
      );
    });
  }

  /// Unik dan berurutan: per hari (INV-261121-0001) atau terus berlanjut (INV-000001).
  Future<String> _nextReceiptNo(DateTime now) async {
    final s = await (db.select(
      db.storeSettingsTable,
    )..where((t) => t.id.equals(_settingsId))).getSingleOrNull();
    final custom = s?.receiptPrefix ?? '';
    final prefix = custom.isEmpty ? 'INV' : custom;
    final daily = s?.dailyReset ?? true;
    final t = db.transactions;
    final count = t.id.count();
    final q = db.selectOnly(t)..addColumns([count]);
    if (daily) q.where(t.businessDate.equals(_dateKey(now)));
    final n = (await q.map((r) => r.read(count)!).getSingle()) + 1;
    if (!daily) return '$prefix-${n.toString().padLeft(6, '0')}';
    final yymmdd =
        '${(now.year % 100).toString().padLeft(2, '0')}'
        '${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    return '$prefix-$yymmdd-${n.toString().padLeft(4, '0')}';
  }

  /// Log mutasi untuk penjualan (change < 0) dan void (change > 0).
  Future<void> _movement(
    String productId,
    StockMovementType type,
    int change,
    String trxId,
  ) async {
    final after =
        await (db.selectOnly(db.products)
              ..addColumns([db.products.stock])
              ..where(db.products.id.equals(productId)))
            .map((r) => r.read(db.products.stock)!)
            .getSingle();
    await db
        .into(db.stockMovements)
        .insert(
          StockMovementsCompanion.insert(
            id: newId(),
            productId: productId,
            type: type.name,
            qtyChange: change,
            stockAfter: after,
            transactionId: Value(trxId),
          ),
        );
  }

  @override
  Stream<List<TransactionView>> watchByDate(DateTime day, {DateTime? until}) {
    final q = db.select(db.transactions)
      ..where(
        (t) => t.businessDate.isBetweenValues(
          _dateKey(day),
          _dateKey(until ?? day),
        ),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.id)]);
    return q.watch().asyncMap((rows) async {
      if (rows.isEmpty) return const <TransactionView>[];
      final items =
          await (db.select(db.transactionItems)
                ..where((i) => i.transactionId.isIn(rows.map((r) => r.id)))
                ..orderBy([(i) => OrderingTerm.asc(i.id)]))
              .get();
      final byTrx = <String, List<TransactionItemRow>>{};
      for (final i in items) {
        (byTrx[i.transactionId] ??= []).add(i);
      }
      return [
        for (final r in rows)
          TransactionView(
            id: r.id,
            receiptNo: r.receiptNo,
            createdAt: r.createdAt,
            method: PaymentMethod.fromDb(r.paymentMethod),
            orderType: r.orderType,
            items: [
              for (final i in byTrx[r.id] ?? const <TransactionItemRow>[])
                TransactionItemView(
                  productId: i.productId,
                  name: i.productName,
                  price: i.price,
                  qty: i.qty,
                  hpp: i.hpp,
                  normalPrice: i.normalPrice,
                ),
            ],
            subtotal: r.subtotal,
            discount: r.discount,
            taxName: r.taxName,
            taxRateBp: r.taxRateBp,
            taxInclusive: r.taxInclusive,
            taxAmount: r.taxAmount,
            total: r.total,
            received: r.received,
            status: r.status == 'void'
                ? TransactionStatus.voided
                : TransactionStatus.completed,
            voidReason: r.voidReason,
            deliveryFee: r.deliveryFee,
            deliveryCourier: r.deliveryCourier,
            deliveryFeeCharged: r.deliveryFeeCharged,
          ),
      ];
    });
  }

  @override
  Future<void> setDelivery(String id, {int? fee, String? courier}) =>
      db.transaction(() async {
        final trx = await (db.select(
          db.transactions,
        )..where((t) => t.id.equals(id))).getSingle();
        if (trx.status == 'void') {
          throw StateError('Transaksi void tidak bisa diubah');
        }
        if (trx.orderType != deliveryOrderType) {
          throw StateError('Bukan pesanan delivery');
        }
        if ((fee ?? 0) < 0) throw ArgumentError('Ongkir tidak boleh minus');
        await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
          TransactionsCompanion(
            // Ongkir yang sudah ditagih ikut total struk, jadi tidak bisa diubah lagi.
            deliveryFee: Value(trx.deliveryFeeCharged ? trx.deliveryFee : fee),
            deliveryCourier: Value(_clean(courier)),
            updatedAt: Value(DateTime.now()),
          ),
        );
        await _log(
          db,
          ActivityEntity.sale,
          id,
          ActivityAction.updated,
          '${trx.receiptNo} (ongkir/kurir)',
        );
      });

  @override
  Future<List<int>> recentDeliveryFees({int limit = 5}) async {
    final t = db.transactions;
    final rows =
        await (db.selectOnly(t)
              ..addColumns([t.deliveryFee])
              ..where(t.deliveryFee.isNotNull())
              ..orderBy([OrderingTerm.desc(t.id)])
              ..limit(50))
            .map((r) => r.read(t.deliveryFee)!)
            .get();
    return rows.toSet().take(limit).toList();
  }

  @override
  Future<void> voidTransaction(String id, String reason) => db.transaction(
    () async {
      final trx = await (db.select(
        db.transactions,
      )..where((t) => t.id.equals(id))).getSingle();
      if (trx.status == 'void') throw StateError('Transaksi sudah di-void');
      if (reason.trim().isEmpty) throw ArgumentError('Alasan void wajib diisi');
      final now = DateTime.now();
      await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          status: const Value('void'),
          voidReason: Value(reason.trim()),
          voidedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await _log(
        db,
        ActivityEntity.sale,
        id,
        ActivityAction.updated,
        '${trx.receiptNo} (void)',
      );
      final items = await (db.select(
        db.transactionItems,
      )..where((i) => i.transactionId.equals(id))).get();
      final p = db.products;
      for (final item in items) {
        await (db.update(p)..where((t) => t.id.equals(item.productId))).write(
          ProductsCompanion.custom(
            stock: p.stock + Variable(item.qty),
            updatedAt: Variable(now),
          ),
        );
        await _movement(item.productId, StockMovementType.voided, item.qty, id);
      }
    },
  );
}

class LocalExpenseRepository implements ExpenseRepository {
  LocalExpenseRepository(this.db);
  final PosDatabase db;

  @override
  Stream<List<ExpenseView>> watchByDate(DateTime day, {DateTime? until}) {
    final q = db.select(db.expenses)
      ..where(
        (e) =>
            e.businessDate.isBetweenValues(
              _dateKey(day),
              _dateKey(until ?? day),
            ) &
            e.deletedAt.isNull(),
      )
      ..orderBy([(e) => OrderingTerm.desc(e.id)]);
    return q.watch().map((rows) => [for (final r in rows) _expense(r)]);
  }

  @override
  Future<List<String>> recentItemsByCategory(
    String category, {
    int limit = 12,
  }) async {
    final rows =
        await (db.select(db.expenses)
              ..where(
                (e) =>
                    e.category.equals(category) &
                    e.deletedAt.isNull() &
                    e.item.isNotNull(),
              )
              ..orderBy([
                (e) => OrderingTerm.desc(e.createdAt),
                (e) => OrderingTerm.desc(e.id),
              ])
              ..limit(100))
            .get();
    final seen = <String>{};
    final items = <String>[];
    for (final r in rows) {
      final raw = r.item?.trim() ?? '';
      if (raw.isEmpty) continue;
      final key = raw.toLowerCase();
      if (seen.add(key)) {
        items.add(raw);
        if (items.length >= limit) break;
      }
    }
    return items;
  }

  @override
  Future<String> save({
    String? id,
    required String category,
    required int amount,
    required ExpensePaymentSource source,
    required DateTime date,
    String? item,
    String? note,
    CostType? costType,
    String? consumableId,
    int qty = 1,
    bool isPlnBill = false,
  }) => db.transaction(() async {
    final trimmedCategory = category.trim();
    if (trimmedCategory.isEmpty) {
      throw ArgumentError('Kategori pengeluaran wajib diisi');
    }
    if (amount <= 0) {
      throw ArgumentError('Nominal pengeluaran harus lebih dari 0');
    }
    if (qty < 1) throw ArgumentError('Jumlah unit minimal 1');
    final link = _clean(consumableId);
    // Beli barang yang termasuk sewa (di luar jatah) tidak ada di HPP, jadi harus masuk
    // biaya tetap supaya ikut di laba.
    final extra =
        link != null &&
        ((await _activeConsumables(db))[link]?.includedInRent ?? false);
    final type = extra
        ? CostType.fixed
        : costType ?? defaultCostType(trimmedCategory);

    final now = DateTime.now();
    final businessDate = _dateKey(date);
    final key = id ?? newId();
    final fields = ExpensesCompanion(
      businessDate: Value(businessDate),
      category: Value(trimmedCategory),
      amount: Value(amount),
      paymentSource: Value(source.dbValue),
      item: Value(_clean(item)),
      note: Value(_clean(note)),
      costType: Value(type.name),
      consumableId: Value(link),
      qty: Value(link == null ? 1 : qty),
      isPlnBill: Value(isPlnBill),
      updatedAt: Value(now),
    );
    if (id == null) {
      await db
          .into(db.expenses)
          .insert(fields.copyWith(id: Value(key), createdAt: Value(now)));
    } else {
      await (db.update(
        db.expenses,
      )..where((e) => e.id.equals(id))).write(fields);
    }
    if (link != null) await _updateLastPrice(link);
    await _log(
      db,
      ActivityEntity.expense,
      key,
      id == null ? ActivityAction.created : ActivityAction.updated,
      _clean(item) ?? trimmedCategory,
    );
    return key;
  });

  /// Harga terakhir bahan = nominal / unit dari pembelian terbaru (tanggal, lalu waktu catat),
  /// supaya mengedit pembelian lama tidak menimpa harga yang lebih baru.
  Future<void> _updateLastPrice(String consumableId) async {
    final latest =
        await (db.select(db.expenses)
              ..where(
                (e) =>
                    e.consumableId.equals(consumableId) & e.deletedAt.isNull(),
              )
              ..orderBy([
                (e) => OrderingTerm.desc(e.businessDate),
                (e) => OrderingTerm.desc(e.createdAt),
                (e) => OrderingTerm.desc(e.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    if (latest == null) return;
    final unitPrice =
        (latest.amount * 2 + latest.qty) ~/ (latest.qty * 2); // half up
    final updated =
        await (db.update(db.consumables)..where(
              (c) =>
                  c.id.equals(consumableId) &
                  c.deletedAt.isNull() &
                  c.kind.equals(ConsumableKind.appliance.dbValue).not() &
                  c.lastPrice.equals(unitPrice).not(),
            ))
            .write(
              ConsumablesCompanion(
                lastPrice: Value(unitPrice),
                updatedAt: Value(DateTime.now()),
              ),
            );
    if (updated > 0) {
      await _recomputeHpp(
        db,
        productIds: await _productsUsing(db, consumableId),
      );
    }
  }

  @override
  Future<void> delete(String id) => db.transaction(() async {
    final now = DateTime.now();
    final row = await (db.select(
      db.expenses,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
    await (db.update(db.expenses)..where((e) => e.id.equals(id))).write(
      ExpensesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    if (row != null) {
      await _log(
        db,
        ActivityEntity.expense,
        id,
        ActivityAction.deleted,
        _clean(row.item) ?? row.category,
      );
    }
  });
}

ExpenseView _expense(ExpenseRow r) => ExpenseView(
  id: r.id,
  category: r.category,
  amount: r.amount,
  source: ExpensePaymentSource.fromDb(r.paymentSource),
  createdAt: r.createdAt,
  businessDate: _parseDateKey(r.businessDate),
  item: r.item,
  note: r.note,
  costType: CostType.fromDb(r.costType),
  consumableId: r.consumableId,
  qty: r.qty,
  isPlnBill: r.isPlnBill,
);

class LocalBepRepository implements BepRepository {
  LocalBepRepository(this.db);
  final PosDatabase db;

  @override
  Future<BepReport> monthReport(DateTime month) {
    final first = DateTime(month.year, month.month);
    return periodReport(first, endOfMonth(first));
  }

  @override
  Future<BepReport> periodReport(DateTime start, DateTime end) async {
    final from = _dateKey(dateOnly(start));
    final to = _dateKey(DateTime(end.year, end.month, end.day + 1));
    final settings = await (db.select(
      db.storeSettingsTable,
    )..where((t) => t.id.equals(_settingsId))).getSingleOrNull();

    final productRows = await (db.select(
      db.products,
    )..where((p) => p.deletedAt.isNull())).get();
    final consumables = await _activeConsumables(db);

    final t = db.transactions;
    final i = db.transactionItems;
    final soldRows =
        await (db.select(i).join([
                innerJoin(t, t.id.equalsExp(i.transactionId)),
              ])
              ..where(
                t.businessDate.isBiggerOrEqualValue(from) &
                    t.businessDate.isSmallerThanValue(to) &
                    t.status.equals('void').not(),
              )
              ..orderBy([OrderingTerm.asc(i.id)]))
            .get();

    // Diskon pesanan dibagi ke itemnya, supaya penjualan dan laba BEP sama dengan uang masuk.
    final rowsByTrx = <String, List<TypedResult>>{};
    for (final r in soldRows) {
      (rowsByTrx[r.readTable(t).id] ??= []).add(r);
    }
    final netByItem = <String, int>{};
    for (final rows in rowsByTrx.values) {
      final net = spreadDiscount([
        for (final r in rows) r.readTable(i).lineTotal,
      ], rows.first.readTable(t).discount);
      for (final (n, r) in rows.indexed) {
        netByItem[r.readTable(i).id] = net[n];
      }
    }

    final deliveryRows =
        await (db.select(t)
              ..where(
                (x) =>
                    x.businessDate.isBiggerOrEqualValue(from) &
                    x.businessDate.isSmallerThanValue(to) &
                    x.status.equals('void').not() &
                    x.orderType.equals(deliveryOrderType),
              )
              ..orderBy([(x) => OrderingTerm.asc(x.id)]))
            .get();

    final expenseRows =
        await (db.select(db.expenses)
              ..where(
                (e) =>
                    e.businessDate.isBiggerOrEqualValue(from) &
                    e.businessDate.isSmallerThanValue(to) &
                    e.deletedAt.isNull(),
              )
              ..orderBy([
                (e) => OrderingTerm.asc(e.businessDate),
                (e) => OrderingTerm.asc(e.id),
              ]))
            .get();

    return buildBepReport(
      start: start,
      end: end,
      daysOpen: openDaysBetween(
        start,
        end,
        workDaysPerWeek: settings?.workDaysPerWeek ?? defaultWorkDaysPerWeek,
        closed: [
          for (final d in settings?.closedDates.split('\n') ?? const <String>[])
            if (DateTime.tryParse(d) case final date?) date,
        ],
      ),
      tariffSenPerKwh: settings?.plnTariffSen ?? defaultPlnTariffSen,
      products: [
        for (final p in productRows)
          ProductView(
            id: p.id,
            name: p.name,
            price: p.price,
            categoryId: p.categoryId,
            active: p.active,
            hpp: p.hpp,
          ),
      ],
      costs: await _loadCosts(db),
      consumables: consumables.values.toList(),
      sold: [
        for (final r in soldRows)
          SoldItem(
            productId: r.readTable(i).productId,
            productName: r.readTable(i).productName,
            date: _parseDateKey(r.readTable(t).businessDate),
            price: r.readTable(i).price,
            qty: r.readTable(i).qty,
            lineTotal: netByItem[r.readTable(i).id]!,
            hpp: r.readTable(i).hpp,
          ),
      ],
      expenses: [for (final e in expenseRows) _expense(e)],
      deliveries: [
        for (final d in deliveryRows)
          DeliveryOrder(
            receiptNo: d.receiptNo,
            date: _parseDateKey(d.businessDate),
            foodTotal: d.deliveryFeeCharged
                ? d.total - (d.deliveryFee ?? 0)
                : d.total,
            courier: d.deliveryCourier,
            fee: d.deliveryFee,
          ),
      ],
    );
  }

  @override
  Future<int> applyCurrentHppToUnsnapshotted() => db.customUpdate(
    'UPDATE transaction_items SET hpp = '
    '(SELECT p.hpp FROM products p WHERE p.id = transaction_items.product_id), updated_at = ? '
    'WHERE hpp IS NULL AND '
    '(SELECT p.hpp FROM products p WHERE p.id = transaction_items.product_id) IS NOT NULL',
    variables: [Variable(DateTime.now())],
    updates: {db.transactionItems},
  );

  @override
  Stream<BepReport> watchPeriodReport(DateTime start, DateTime end) async* {
    yield await periodReport(start, end);
    final tables = TableUpdateQuery.onAllTables([
      db.storeSettingsTable,
      db.products,
      db.transactions,
      db.transactionItems,
      db.expenses,
      db.consumables,
      db.productCostComponents,
      db.productConsumables,
    ]);
    await for (final _ in db.tableUpdates(tables)) {
      yield await periodReport(start, end);
    }
  }
}

class LocalWhatsappRepository implements WhatsappRepository {
  LocalWhatsappRepository(this.db);
  final PosDatabase db;

  @override
  Future<void> log({
    required String phone,
    required WhatsappKind kind,
    required String message,
    String? transactionId,
    String? receiptNo,
  }) => db
      .into(db.whatsappMessages)
      .insert(
        WhatsappMessagesCompanion.insert(
          id: newId(),
          phone: phone,
          kind: kind.dbValue,
          message: message,
          transactionId: Value(transactionId),
          receiptNo: Value(receiptNo),
        ),
      );

  @override
  Future<void> linkReceipt({
    required String phone,
    required String transactionId,
    required String receiptNo,
  }) async {
    final last =
        await (db.select(db.whatsappMessages)
              ..where(
                (t) =>
                    t.phone.equals(phone) &
                    t.kind.equals(WhatsappKind.broadcast.dbValue) &
                    t.receiptNo.isNull() &
                    t.deletedAt.isNull(),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.id)])
              ..limit(1))
            .getSingleOrNull();
    if (last == null) return;
    await (db.update(
      db.whatsappMessages,
    )..where((t) => t.id.equals(last.id))).write(
      WhatsappMessagesCompanion(
        transactionId: Value(transactionId),
        receiptNo: Value(receiptNo),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Stream<List<WhatsappMessageView>> watch() {
    final w = db.whatsappMessages;
    final q = db.select(w)
      ..where((t) => t.deletedAt.isNull())
      // UUID v7 berurutan waktu, jadi id desc = terbaru dulu (createdAt hanya presisi detik).
      ..orderBy([(t) => OrderingTerm.desc(t.id)]);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          WhatsappMessageView(
            id: r.id,
            phone: r.phone,
            kind: WhatsappKind.fromDb(r.kind),
            message: r.message,
            sentAt: r.createdAt,
            receiptNo: r.receiptNo,
          ),
      ],
    );
  }
}

class LocalPriceEventRepository implements PriceEventRepository {
  LocalPriceEventRepository(this.db);
  final PosDatabase db;

  @override
  Stream<List<PriceEventRule>> watch() {
    final e = db.priceEvents;
    final i = db.priceEventItems;
    final q =
        db.select(e).join([
            leftOuterJoin(i, i.eventId.equalsExp(e.id) & i.deletedAt.isNull()),
          ])
          ..where(e.deletedAt.isNull())
          ..orderBy([OrderingTerm.desc(e.id)]);
    return q.watch().map((rows) {
      final events = <String, PriceEventRow>{};
      final prices = <String, Map<String, int>>{};
      for (final r in rows) {
        final event = r.readTable(e);
        events[event.id] = event;
        final map = prices[event.id] ??= {};
        if (r.readTableOrNull(i) case final item?) {
          map[item.productId] = item.price;
        }
      }
      return [
        for (final v in events.values)
          PriceEventRule(
            id: v.id,
            name: v.name,
            startAt: v.startAt,
            endAt: v.endAt,
            updatedAt: v.updatedAt,
            prices: prices[v.id]!,
          ),
      ];
    });
  }

  @override
  Future<String> save({
    String? id,
    required String name,
    required DateTime startAt,
    DateTime? endAt,
    required Map<String, int> prices,
  }) => db.transaction(() async {
    final title = name.trim();
    if (title.isEmpty) throw ArgumentError('Nama event wajib diisi');
    if (endAt != null && !endAt.isAfter(startAt)) {
      throw ArgumentError('Waktu selesai harus sesudah waktu mulai');
    }
    if (prices.isEmpty) throw ArgumentError('Pilih minimal satu menu');
    if (prices.values.any((p) => p < 0)) {
      throw ArgumentError('Harga tidak boleh minus');
    }
    final now = DateTime.now();
    final key = id ?? newId();
    await db
        .into(db.priceEvents)
        .insertOnConflictUpdate(
          PriceEventsCompanion.insert(
            id: key,
            name: title,
            startAt: startAt,
            endAt: Value(endAt),
            updatedAt: Value(now),
          ),
        );
    await (db.update(
      db.priceEventItems,
    )..where((t) => t.eventId.equals(key) & t.deletedAt.isNull())).write(
      PriceEventItemsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
    for (final MapEntry(key: productId, value: price) in prices.entries) {
      await db
          .into(db.priceEventItems)
          .insert(
            PriceEventItemsCompanion.insert(
              id: newId(),
              eventId: key,
              productId: productId,
              price: price,
            ),
          );
    }
    await _log(
      db,
      ActivityEntity.priceEvent,
      key,
      id == null ? ActivityAction.created : ActivityAction.updated,
      title,
    );
    return key;
  });

  @override
  Future<void> endNow(String id) {
    final now = DateTime.now();
    return _write(
      id,
      PriceEventsCompanion(endAt: Value(now), updatedAt: Value(now)),
      ActivityAction.updated,
    );
  }

  @override
  Future<void> delete(String id) {
    final now = DateTime.now();
    return _write(
      id,
      PriceEventsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      ActivityAction.deleted,
    );
  }

  Future<void> _write(
    String id,
    PriceEventsCompanion fields,
    ActivityAction action,
  ) => db.transaction(() async {
    final q = db.select(db.priceEvents)..where((t) => t.id.equals(id));
    final row = await q.getSingle();
    await (db.update(
      db.priceEvents,
    )..where((t) => t.id.equals(id))).write(fields);
    await _log(db, ActivityEntity.priceEvent, id, action, row.name);
  });
}
