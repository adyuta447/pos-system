import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_printer/pos_printer.dart';

import 'demo_boot.dart';
import 'license/license.dart';
import 'license/license_controller.dart';

final databaseProvider = Provider<PosDatabase>((ref) {
  final db = PosDatabase();
  ref.onDispose(db.close);
  return db;
});

// Repository: satu-satunya titik yang diganti saat sumber data pindah ke API (v1.0).
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => LocalSettingsRepository(ref.watch(databaseProvider)),
);
final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => LocalCatalogRepository(ref.watch(databaseProvider)),
);
final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => LocalTransactionRepository(ref.watch(databaseProvider)),
);
final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => LocalExpenseRepository(ref.watch(databaseProvider)),
);

final priceEventRepositoryProvider = Provider<PriceEventRepository>(
  (ref) => LocalPriceEventRepository(ref.watch(databaseProvider)),
);
final priceEventsProvider = StreamProvider<List<PriceEventRule>>(
  (ref) => ref.watch(priceEventRepositoryProvider).watch(),
);

/// Jam perangkat; diganti jam palsu di tes.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

final syncRepositoryProvider = Provider<SyncRepository>(
  (ref) => SyncRepository(
    ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Transaksi dan pengeluaran yang belum terkirim ke server.
final pendingCountsProvider = StreamProvider<PendingCounts>(
  (ref) => ref.watch(syncRepositoryProvider).watchPendingCounts(),
);

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => LocalActivityRepository(ref.watch(databaseProvider)),
);
// shortcut: Notification Center memuat 100 aktivitas terakhir, tanpa paginasi; tambah paginasi bila perlu riwayat lebih panjang.
final activityProvider = StreamProvider<List<ActivityView>>(
  (ref) => ref.watch(activityRepositoryProvider).watchRecent(limit: 100),
);

final whatsappRepositoryProvider = Provider<WhatsappRepository>(
  (ref) => LocalWhatsappRepository(ref.watch(databaseProvider)),
);

final printerServiceProvider = Provider<PrinterService>(
  (ref) => const UnavailablePrinterService(),
);

final settingsProvider = StreamProvider<StoreSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// Semua produk yang belum dihapus (aktif dan nonaktif).
final productsProvider = StreamProvider<List<ProductView>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchProducts(),
);

final categoriesProvider = StreamProvider<List<CategoryView>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchCategories(),
);

final subcategoriesProvider = StreamProvider<List<SubcategoryView>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchSubcategories(),
);

/// Riwayat pesan WhatsApp yang dibuka dari app, terbaru dulu.
final whatsappMessagesProvider = StreamProvider<List<WhatsappMessageView>>(
  (ref) => ref.watch(whatsappRepositoryProvider).watch(),
);

/// Rentang tanggal inklusif, untuk Laporan penjualan.
final transactionsByRangeProvider = StreamProvider.autoDispose
    .family<List<TransactionView>, DateSpan>(
      (ref, r) => ref
          .watch(transactionRepositoryProvider)
          .watchByDate(r.from, until: r.to),
    );

/// Rentang tanggal inklusif, untuk Riwayat dan Biaya.
final expensesByRangeProvider = StreamProvider.autoDispose
    .family<List<ExpenseView>, DateSpan>(
      (ref, r) =>
          ref.watch(expenseRepositoryProvider).watchByDate(r.from, until: r.to),
    );

final movementsProvider =
    StreamProvider.family<List<StockMovementView>, String>(
      (ref, productId) =>
          ref.watch(catalogRepositoryProvider).watchMovements(productId),
    );

/// Dicabut saat lisensi tidak aktif.
const licenseLockedPermissions = {
  Permission.processSale,
  Permission.voidSale,
  Permission.manageProducts,
  Permission.manageStock,
  Permission.manageSettings,
  Permission.managePrinter,
  Permission.manageExpenses,
  Permission.writeData,
};

/// Pre-launch: satu pengguna dengan akses penuh. v1.2: mapping role ke daftar permission.
final permissionsProvider = Provider<Set<Permission>>(
  (ref) => permissionsFor(
    demo: isDemoBuild,
    status: ref.watch(licenseStatusProvider),
  ),
);

/// Lisensi tidak pernah mengunci build demo.
Set<Permission> permissionsFor({
  required bool demo,
  required LicenseStatus? status,
}) => Permission.values.toSet().difference(
  demo
      ? demoLockedPermissions
      : status == LicenseStatus.active
      ? const {}
      : licenseLockedPermissions,
);

final bepRepositoryProvider = Provider<BepRepository>(
  (ref) => LocalBepRepository(ref.watch(databaseProvider)),
);

/// Gas, minyak, dan listrik alat.
final consumablesProvider = StreamProvider<List<ConsumableView>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchConsumables(),
);

final productCostProvider = StreamProvider.family<ProductCost, String>(
  (ref, productId) =>
      ref.watch(catalogRepositoryProvider).watchProductCost(productId),
);

/// Laporan BEP untuk rentang tanggal (inklusif). Bulan penuh: awal bulan sampai [endOfMonth].
typedef BepPeriod = ({DateTime start, DateTime end});

final bepReportProvider = StreamProvider.autoDispose
    .family<BepReport, BepPeriod>(
      (ref, p) =>
          ref.watch(bepRepositoryProvider).watchPeriodReport(p.start, p.end),
    );

/// Produk yang harus langsung terpilih saat halaman Produk dibuka (dari notifikasi).
final focusProductProvider = NotifierProvider<FocusProduct, String?>(
  FocusProduct.new,
);

class FocusProduct extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String id) => state = id;
  void clear() => state = null;
}
