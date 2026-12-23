import 'package:freezed_annotation/freezed_annotation.dart';

import 'bep.dart';
import 'money.dart';
import 'price_event.dart';
import 'tax.dart';

part 'models.freezed.dart';

enum PaymentMethod {
  cash('cash', 'Tunai'),
  qrisManual('qris_manual', 'QRIS');

  const PaymentMethod(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static PaymentMethod fromDb(String v) =>
      values.firstWhere((m) => m.dbValue == v);
}

enum TransactionStatus { completed, voided }

/// Lebar kertas thermal dan jumlah karakter per baris (font A).
enum PaperWidth {
  mm58(32),
  mm80(48);

  const PaperWidth(this.chars);
  final int chars;
}

enum StockMovementType {
  initial('Stok awal'),
  sale('Penjualan'),
  voided('Void'),
  restock('Barang masuk'),
  damaged('Rusak'),
  opname('Selisih opname'),
  other('Lainnya');

  const StockMovementType(this.label);
  final String label;

  /// Alasan yang bisa dipilih saat penyesuaian manual.
  static const manual = [restock, damaged, opname, other];
}

const orderTypes = ['Dine in', 'Take away', 'Delivery'];
const deliveryOrderType = 'Delivery';

/// Kurir bawaan; toko bisa menambah kurir sendiri ([StoreSettings.customCouriers]).
const deliveryCouriers = ['Gojek', 'Grab', 'Maxim', 'Kurir sendiri'];

@freezed
abstract class CategoryView with _$CategoryView {
  const factory CategoryView({
    required String id,
    required String name,
    @Default(true) bool active,
  }) = _CategoryView;
}

@freezed
abstract class SubcategoryView with _$SubcategoryView {
  const factory SubcategoryView({
    required String id,
    required String categoryId,
    required String name,
    @Default(true) bool active,
  }) = _SubcategoryView;
}

enum WhatsappKind {
  receipt('receipt', 'Struk'),
  broadcast('broadcast', 'Pesan');

  final String dbValue;
  final String label;
  const WhatsappKind(this.dbValue, this.label);

  static WhatsappKind fromDb(String v) =>
      values.firstWhere((k) => k.dbValue == v);
}

/// Satu pesan yang dibuka di WhatsApp (struk atau pesan massal).
@freezed
abstract class WhatsappMessageView with _$WhatsappMessageView {
  const factory WhatsappMessageView({
    required String id,

    /// Sudah dinormalisasi: 628…
    required String phone,
    required WhatsappKind kind,
    required String message,
    required DateTime sentAt,
    String? receiptNo,
  }) = _WhatsappMessageView;
}

@freezed
abstract class ProductView with _$ProductView {
  const ProductView._();
  const factory ProductView({
    required String id,
    required String name,
    required int price,
    required String categoryId,
    @Default('') String categoryName,

    /// Opsional; selalu milik [categoryId] (dijaga repository).
    String? subcategoryId,
    @Default('') String subcategoryName,
    String? sku,
    String? photoPath,
    @Default(0) int stock,
    @Default(0) int minStock,
    @Default(true) bool active,

    /// Produk yang sudah pernah terjual hanya bisa dinonaktifkan, tidak dihapus.
    @Default(false) bool hasSales,

    /// HPP per porsi (cache dari komponen biaya). Null = "HPP belum diatur", bukan 0.
    int? hpp,

    /// Hanya terisi saat event harga aktif ([withEventPrice]): [price] lalu berisi harga event.
    int? normalPrice,
    String? eventName,
    DateTime? eventEndAt,

    /// Terakhir diubah: edit, ubah stok, terjual, atau void.
    DateTime? updatedAt,
  }) = _ProductView;

  bool get soldOut => stock <= 0;
  bool get lowStock => !soldOut && stock <= minStock;
}

@freezed
abstract class CartItem with _$CartItem {
  const CartItem._();
  const factory CartItem({
    required String productId,
    required String name,
    required int price,
    required int qty,
    required int stock,

    /// Harga normal saat harga event dipakai; null = harga normal.
    int? normalPrice,

    /// Ditandai saat checkout ditolak karena stok tidak cukup.
    @Default(false) bool outOfStock,
  }) = _CartItem;

  int get lineTotal => price * qty;
}

@freezed
abstract class Cart with _$Cart {
  const Cart._();
  const factory Cart({
    @Default(<CartItem>[]) List<CartItem> items,
    @Default(TaxSettings()) TaxSettings tax,
    @Default('Dine in') String orderType,

    /// Ongkir delivery yang ditagih ke pelanggan: masuk total dan struk, tidak kena pajak.
    /// Wajib diisi (boleh 0) untuk pesanan delivery. Null = belum diisi.
    int? deliveryFee,
    String? deliveryCourier,

    /// Memotong [subtotal] sebelum pajak; ongkir tidak ikut dipotong.
    Discount? discount,
  }) = _Cart;

  bool get isEmpty => items.isEmpty;
  int get itemCount => items.fold(0, (s, i) => s + i.qty);
  int get subtotal => items.fold(0, (s, i) => s + i.lineTotal);

  /// Diskon dalam rupiah, tidak pernah melebihi [subtotal].
  int get discountAmount => switch (discount) {
    null => 0,
    final d =>
      subtotal -
          applyBatch(normalPrice: subtotal, mode: d.mode, value: d.value),
  };
  TaxResult get totals => calculateTax(subtotal - discountAmount, tax);

  /// Ongkir yang ditagih; 0 untuk pesanan non-delivery.
  int get deliveryCharge =>
      orderType == deliveryOrderType ? (deliveryFee ?? 0) : 0;

  /// Yang dibayar pelanggan: barang - diskon + pajak + ongkir.
  int get total => totals.total + deliveryCharge;

  /// Null saat pajak nonaktif: baris pajak disembunyikan.
  String? get taxLabel => tax.enabled
      ? formatTaxLabel(tax.name, tax.rateBp, inclusive: tax.inclusive)
      : null;
  int qtyOf(String productId) =>
      items.where((i) => i.productId == productId).fold(0, (s, i) => s + i.qty);
}

@freezed
abstract class TransactionItemView with _$TransactionItemView {
  const TransactionItemView._();
  const factory TransactionItemView({
    required String productId,
    required String name,
    required int price,
    required int qty,

    /// Snapshot HPP saat checkout; null bila produk belum punya HPP waktu itu.
    int? hpp,

    /// Snapshot harga normal bila [price] adalah harga event; null = tanpa event.
    int? normalPrice,
  }) = _TransactionItemView;

  int get lineTotal => price * qty;
}

@freezed
abstract class TransactionView with _$TransactionView {
  const TransactionView._();
  const factory TransactionView({
    required String id,
    required String receiptNo,
    required DateTime createdAt,
    required PaymentMethod method,
    required String orderType,
    required List<TransactionItemView> items,
    required int subtotal,
    required String taxName,
    required int taxRateBp,
    required bool taxInclusive,
    required int taxAmount,
    required int total,
    required int received,
    @Default(TransactionStatus.completed) TransactionStatus status,
    String? voidReason,
    int? deliveryFee,
    String? deliveryCourier,

    /// True bila [deliveryFee] ikut dalam [total]. Order lama (ongkir hanya dicatat) false.
    @Default(false) bool deliveryFeeCharged,

    /// Diskon dalam rupiah dari [subtotal], sebelum pajak.
    @Default(0) int discount,
  }) = _TransactionView;

  int get deliveryCharge => deliveryFeeCharged ? (deliveryFee ?? 0) : 0;

  /// Potongan dari harga event. Event yang menaikkan harga tidak dihitung.
  int get savings => items.fold(0, (s, i) {
    final cut = (i.normalPrice ?? i.price) - i.price;
    return cut > 0 ? s + cut * i.qty : s;
  });

  /// Nilai tiap item setelah [discount] dibagi rata menurut harganya; urutan sama dengan [items].
  List<int> get netLineTotals =>
      spreadDiscount([for (final i in items) i.lineTotal], discount);

  int get change => received - total;
  int get itemCount => items.fold(0, (s, i) => s + i.qty);
  bool get isVoid => status == TransactionStatus.voided;
  bool get isDelivery => orderType == deliveryOrderType;
  String? get taxLabel =>
      formatTaxLabel(taxName, taxRateBp, inclusive: taxInclusive);
}

@freezed
abstract class StockMovementView with _$StockMovementView {
  const factory StockMovementView({
    required String id,
    required String productId,
    required StockMovementType type,
    required int qtyChange,
    required int stockAfter,
    required DateTime createdAt,
    String? note,
  }) = _StockMovementView;
}

@freezed
abstract class StoreSettings with _$StoreSettings {
  const factory StoreSettings({
    @Default(false) bool setupDone,
    @Default('') String storeName,
    @Default('') String address,
    @Default('') String phone,
    @Default('') String receiptHeader,
    @Default('Terima kasih atas kunjungan Anda') String receiptFooter,
    String? logoPath,
    @Default('INV') String receiptPrefix,

    /// true: nomor struk mulai dari 1 setiap hari (INV-261121-0001).
    @Default(true) bool dailyReset,
    @Default(TaxSettings()) TaxSettings tax,
    @Default(PaperWidth.mm58) PaperWidth paper,
    String? printerAddress,
    String? printerName,
    @Default('Pengguna') String userName,
    String? userPhotoPath,

    /// Tarif listrik PLN dalam sen per kWh: Rp1.444,70 = 144470.
    @Default(defaultPlnTariffSen) int plnTariffSen,

    /// Hari kerja per minggu (5, 6, atau 7) dan tanggal libur tambahan; dasar hitung hari buka BEP.
    @Default(defaultWorkDaysPerWeek) int workDaysPerWeek,
    @Default(<DateTime>[]) List<DateTime> closedDates,

    /// Warna merek ARGB untuk aksen app dan Excel, diambil dari logo atau dipilih. Null = hitam.
    int? brandColor,

    /// Tema warna: 'warm', 'light', atau 'dark' (PosScheme di pos_ui).
    @Default('warm') String colorScheme,

    /// Gambar QRIS toko: ditampilkan saat bayar QRIS dan bisa dikirim ke pelanggan.
    String? qrisImagePath,

    /// Kurir/provider delivery buatan toko, di luar [deliveryCouriers].
    @Default(<String>[]) List<String> customCouriers,

    /// Cetak baris "Potongan harga" di struk.
    @Default(false) bool showSavings,
  }) = _StoreSettings;
}

/// Satu baris struk yang sudah dipotong sesuai lebar kertas.
/// Preview dan printer membaca daftar yang sama, jadi hasilnya identik.
@freezed
abstract class ReceiptLine with _$ReceiptLine {
  const factory ReceiptLine(String text, {@Default(false) bool bold}) =
      _ReceiptLine;
}

enum ExpensePaymentSource {
  cash('cash', 'Tunai (Laci)'),
  nonCash('non_cash', 'Non-tunai');

  const ExpensePaymentSource(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static ExpensePaymentSource fromDb(String v) => values.firstWhere(
    (s) => s.dbValue == v,
    orElse: () => ExpensePaymentSource.cash,
  );
}

const expenseCategoryPresets = [
  'Bahan baku',
  'Logistik',
  'Operasional',
  'Kemasan',
  'Lainnya',
];

/// Kategori yang biayanya sudah masuk HPP per porsi (dibeli = kas keluar, bukan biaya laba).
const variableExpenseCategories = {'Bahan baku', 'Kemasan'};

/// Jenis biaya bawaan untuk kategori pengeluaran; pemilik masih bisa mengubahnya.
CostType defaultCostType(String category) =>
    variableExpenseCategories.contains(category)
    ? CostType.variable
    : CostType.fixed;

@freezed
abstract class ExpenseView with _$ExpenseView {
  const factory ExpenseView({
    required String id,
    required String category,
    required int amount,
    required ExpensePaymentSource source,
    required DateTime createdAt,

    /// Tanggal laporan (bisa berbeda dari [createdAt] bila dicatat untuk hari lain).
    DateTime? businessDate,
    String? item,
    String? note,
    @Default(CostType.fixed) CostType costType,

    /// Pembelian bahan habis pakai (gas, minyak); mengubah harga terakhirnya.
    String? consumableId,

    /// Jumlah unit yang dibeli (tabung, jerigen). Hanya dipakai bila [consumableId] terisi.
    @Default(1) int qty,

    /// Tagihan listrik PLN bulanan; bagian alat yang sudah di HPP dikurangkan dari biaya tetap.
    @Default(false) bool isPlnBill,
  }) = _ExpenseView;
}

const defaultWorkDaysPerWeek = 6;
const defaultPlnTariffSen = 144470;

/// Takaran bahan baku disimpan × 1000: 0,5 pcs = 500, 200 g = 200000.
const ingredientAmountScale = 1000;

enum ConsumableKind {
  /// Beras, ayam, cabai: harga per kemasan ÷ isi kemasan (g/ml/pcs) × takaran per porsi.
  /// Kolom dipakai ulang: [ConsumableView.unitLabel] = satuan takaran,
  /// [ConsumableView.portionsPerUnit] = isi kemasan, bobot tautan = takaran dalam per seribu
  /// satuan ([ingredientAmountScale]), supaya 0,5 pcs atau 1,5 g bisa disimpan.
  ingredient('ingredient', 'Bahan baku'),

  /// Gas, minyak: harga per unit dibagi porsi per unit.
  yieldBased('yield', 'Bahan habis pakai'),

  /// Listrik alat khusus (rice cooker, blender): watt × menit.
  appliance('appliance', 'Listrik alat');

  const ConsumableKind(this.dbValue, this.label);
  final String dbValue;
  final String label;

  /// Dibeli lewat Pengeluaran (punya harga terakhir); listrik alat tidak.
  bool get purchased => this != appliance;

  static ConsumableKind fromDb(String v) => values.firstWhere(
    (k) => k.dbValue == v,
    orElse: () => ConsumableKind.yieldBased,
  );
}

/// Biaya variabel yang dipakai banyak produk: gas, minyak, atau listrik satu alat.
@freezed
abstract class ConsumableView with _$ConsumableView {
  const ConsumableView._();
  const factory ConsumableView({
    required String id,
    required String name,
    required ConsumableKind kind,

    /// "tabung", "jerigen"; kosong untuk alat.
    @Default('') String unitLabel,
    @Default(0) int lastPrice,
    int? portionsPerUnit,
    int? watt,
    int? cookMinutes,
    @Default(0) int warmWatt,
    @Default(0) int warmMinutes,
    int? portionsPerCook,

    /// Sudah dibayar lewat sewa: biaya per porsinya 0.
    @Default(false) bool includedInRent,

    /// Jatah per bulan dalam sewa (unit beli untuk gas/minyak, kWh untuk alat). Null = tanpa batas.
    int? monthlyQuota,
  }) = _ConsumableView;

  /// Porsi (berbobot) yang ditutup jatah bulanan; null bila tidak bisa dihitung.
  int? get quotaPortions {
    final quota = monthlyQuota;
    if (!includedInRent || quota == null) return null;
    if (kind == ConsumableKind.yieldBased) {
      final ppu = this.portionsPerUnit;
      return ppu == null || ppu <= 0 ? null : quota * ppu;
    }
    final ppc = portionsPerCook;
    if (kind != ConsumableKind.appliance || ppc == null || ppc <= 0) {
      return null;
    }
    // 1 kWh = 60.000 watt-menit.
    final wattMinutes =
        (watt ?? 0) * (cookMinutes ?? 0) + warmWatt * warmMinutes;
    return wattMinutes <= 0 ? null : quota * 60000 * ppc ~/ wattMinutes;
  }

  /// Biaya listrik sekali pakai alat; null bila bukan alat atau watt/menit belum diisi.
  int? costPerCook({required int tariffSenPerKwh}) =>
      kind != ConsumableKind.appliance || watt == null || cookMinutes == null
      ? null
      : applianceCostPerCook(
          watt: watt!,
          cookMinutes: cookMinutes!,
          warmWatt: warmWatt,
          warmMinutes: warmMinutes,
          tariffSenPerKwh: tariffSenPerKwh,
        );

  /// Biaya per porsi dengan bobot pemakaian, dibulatkan sekali.
  /// Null bila data belum lengkap (porsi per unit / porsi per masak kosong).
  int? costPerPortion({int weight = 1, required int tariffSenPerKwh}) {
    // Sewa sudah dihitung sebagai biaya tetap; dihitung per porsi juga berarti dobel.
    if (includedInRent) return 0;
    switch (kind) {
      case ConsumableKind.ingredient:
      case ConsumableKind.yieldBased:
        final ppu = this.portionsPerUnit;
        if (ppu == null || ppu <= 0) return null;
        // Bahan baku: weight = takaran × 1000, jadi isi kemasan ikut dikali 1000 (tetap eksak).
        final scale = kind == ConsumableKind.ingredient
            ? ingredientAmountScale
            : 1;
        return yieldCostPerPortion(
          purchasePrice: lastPrice,
          portionsPerUnit: ppu * scale,
          weight: weight,
        );
      case ConsumableKind.appliance:
        final ppc = portionsPerCook;
        if (ppc == null || ppc <= 0 || watt == null || cookMinutes == null) {
          return null;
        }
        // watt-menit linier terhadap watt: kali bobot di watt supaya tetap satu kali pembulatan.
        return applianceCostPerPortion(
          watt: watt! * weight,
          cookMinutes: cookMinutes!,
          warmWatt: warmWatt * weight,
          warmMinutes: warmMinutes,
          tariffSenPerKwh: tariffSenPerKwh,
          portionsPerCook: ppc,
        );
    }
  }
}

/// Komponen biaya langsung per porsi: ayam, nasi, bumbu, kemasan.
@freezed
abstract class DirectCost with _$DirectCost {
  const factory DirectCost({
    required String name,
    required int costPerPortion,
  }) = _DirectCost;
}

@freezed
abstract class ConsumableLink with _$ConsumableLink {
  const factory ConsumableLink({
    required String consumableId,
    @Default(1) int weight,
  }) = _ConsumableLink;
}

/// Susunan HPP satu produk. Kosong (tanpa komponen dan tanpa bahan) = HPP belum diatur.
@freezed
abstract class ProductCost with _$ProductCost {
  const ProductCost._();
  const factory ProductCost({
    required String productId,
    @Default(<DirectCost>[]) List<DirectCost> direct,
    @Default(<ConsumableLink>[]) List<ConsumableLink> consumables,
  }) = _ProductCost;

  bool get isEmpty => direct.isEmpty && consumables.isEmpty;

  /// HPP per porsi (variable costing). Null bila kosong. Bahan yang hilang atau belum lengkap
  /// dihitung 0, supaya satu data kurang tidak menghapus HPP yang lain.
  int? hpp(Map<String, ConsumableView> byId, {required int tariffSenPerKwh}) {
    if (isEmpty) return null;
    var sum = 0;
    for (final d in direct) {
      sum += d.costPerPortion;
    }
    for (final l in consumables) {
      sum +=
          byId[l.consumableId]?.costPerPortion(
            weight: l.weight,
            tariffSenPerKwh: tariffSenPerKwh,
          ) ??
          0;
    }
    return sum;
  }
}
