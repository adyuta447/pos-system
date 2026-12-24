// Baris Drift ke JSON `POST /api/v1/sync` (docs/API-CONTRACT.md §9). Satu field bertipe salah
// menggagalkan seluruh request, jadi nama dan tipe harus persis kontrak.
import 'database.dart';

String syncTime(DateTime d) => d.toUtc().toIso8601String();

String? _syncTimeOrNull(DateTime? d) => d == null ? null : syncTime(d);

Map<String, Object?> settingsJson(SettingsRow s) => {
  'work_days_per_week': s.workDaysPerWeek,
  'closed_dates': [
    for (final line in s.closedDates.split('\n'))
      if (DateTime.tryParse(line) case final date?)
        date.toIso8601String().substring(0, 10),
  ],
};

Map<String, Object?> categoryJson(CategoryRow c) => {
  'id': c.id,
  'name': c.name,
  'active': c.active,
  'created_at': syncTime(c.createdAt),
  'updated_at': syncTime(c.updatedAt),
  'deleted_at': _syncTimeOrNull(c.deletedAt),
};

Map<String, Object?> productJson(ProductRow p) => {
  'id': p.id,
  'category_id': p.categoryId,
  'name': p.name,
  'sku': p.sku,
  'price': p.price,
  'stock': p.stock,
  'min_stock': p.minStock,
  'active': p.active,
  'hpp': p.hpp,
  // Listrik alat tidak dihitung per produk di tablet.
  'electricity_per_portion': 0,
  'created_at': syncTime(p.createdAt),
  'updated_at': syncTime(p.updatedAt),
  'deleted_at': _syncTimeOrNull(p.deletedAt),
};

/// [items] = item milik [t].
Map<String, Object?> transactionJson(
  TransactionRow t,
  List<TransactionItemRow> items,
) => {
  'id': t.id,
  'receipt_no': t.receiptNo,
  'business_date': t.businessDate,
  'order_type': t.orderType,
  'payment_method': t.paymentMethod,
  'subtotal': t.subtotal,
  // Belum dibaca server; dikirim supaya sudah tersedia saat server mendukungnya.
  'discount': t.discount,
  'tax_name': t.taxName,
  'tax_rate_bp': t.taxRateBp,
  'tax_inclusive': t.taxInclusive,
  'tax_amount': t.taxAmount,
  'total': t.total,
  'received': t.received,
  'change_amount': t.changeAmount,
  'status': t.status,
  'void_reason': t.voidReason,
  'voided_at': _syncTimeOrNull(t.voidedAt),
  'delivery_fee': t.deliveryFee,
  'delivery_fee_charged': t.deliveryFeeCharged,
  'delivery_courier': t.deliveryCourier,
  'created_at': syncTime(t.createdAt),
  'updated_at': syncTime(t.updatedAt),
  'items': [for (final i in items) itemJson(i)],
};

/// line_total dikirim apa adanya (sebelum diskon transaksi).
Map<String, Object?> itemJson(TransactionItemRow i) => {
  'id': i.id,
  'product_id': i.productId,
  'product_name': i.productName,
  'price': i.price,
  'qty': i.qty,
  'line_total': i.lineTotal,
  'hpp': i.hpp,
  'created_at': syncTime(i.createdAt),
  'updated_at': syncTime(i.updatedAt),
};

Map<String, Object?> expenseJson(ExpenseRow e) => {
  'id': e.id,
  'business_date': e.businessDate,
  'category': e.category,
  'item': e.item,
  'note': e.note,
  'qty': e.qty,
  'amount': e.amount,
  'payment_source': e.paymentSource,
  'cost_type': e.costType,
  'is_pln_bill': e.isPlnBill,
  'created_at': syncTime(e.createdAt),
  'updated_at': syncTime(e.updatedAt),
  'deleted_at': _syncTimeOrNull(e.deletedAt),
};
