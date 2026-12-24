import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
// Kelas baris tidak diekspor lewat pos_data.dart.
import 'package:pos_data/src/database.dart';
import 'package:pos_data/src/sync_payload.dart';

// Waktu lokal; di kontrak harus keluar sebagai UTC.
final _at = DateTime.utc(2026, 12, 11, 5).toLocal();
final _later = DateTime.utc(2026, 12, 12, 6).toLocal();
const _atJson = '2026-12-11T05:00:00.000Z';
const _laterJson = '2026-12-12T06:00:00.000Z';

SettingsRow _settings(String closedDates) => SettingsRow(
  id: 's',
  createdAt: _at,
  updatedAt: _at,
  setupDone: true,
  storeName: 'Toko',
  address: '',
  phone: '',
  receiptHeader: '',
  receiptFooter: '',
  receiptPrefix: 'INV',
  dailyReset: true,
  taxEnabled: false,
  taxName: 'PPN',
  taxRateBp: 1100,
  taxInclusive: false,
  paper: 'mm58',
  plnTariffSen: 144470,
  daysOpenPerMonth: 26,
  workDaysPerWeek: 6,
  closedDates: closedDates,
  colorScheme: 'warm',
  customCouriers: '',
  showSavings: false,
);

final _category = CategoryRow(
  id: 'c1',
  createdAt: _at,
  updatedAt: _later,
  name: 'Makanan',
  active: true,
);

final _product = ProductRow(
  id: 'p1',
  createdAt: _at,
  updatedAt: _later,
  categoryId: 'c1',
  subcategoryId: 'sub1',
  name: 'Nasi Ayam',
  price: 20000,
  stock: -1,
  minStock: 5,
  photoPath: '/x.jpg',
  active: true,
);

final _transaction = TransactionRow(
  id: 't1',
  createdAt: _at,
  updatedAt: _later,
  receiptNo: 'INV-001',
  businessDate: '2026-12-11',
  orderType: 'Delivery',
  paymentMethod: 'qris_manual',
  subtotal: 20000,
  discount: 2000,
  taxName: 'PPN',
  taxRateBp: 1100,
  taxInclusive: false,
  taxAmount: 1980,
  total: 29980,
  received: 29980,
  changeAmount: 0,
  status: 'void',
  voidReason: 'salah input',
  voidedAt: _later,
  deliveryFee: 10000,
  deliveryCourier: 'Gojek',
  deliveryFeeCharged: true,
  deliveryFeeSource: 'cash',
);

final _item = TransactionItemRow(
  id: 'i1',
  createdAt: _at,
  updatedAt: _later,
  transactionId: 't1',
  productId: 'p1',
  productName: 'Nasi Ayam',
  price: 20000,
  qty: 1,
  lineTotal: 20000,
  normalPrice: 22000,
);

final _expense = ExpenseRow(
  id: 'e1',
  createdAt: _at,
  updatedAt: _later,
  deletedAt: _later,
  businessDate: '2026-12-11',
  category: 'Bahan',
  amount: 2500000,
  paymentSource: 'non_cash',
  item: 'Ayam',
  costType: 'variable',
  consumableId: 'k1',
  qty: 2,
  isPlnBill: false,
);

void main() {
  test('syncTime converts to UTC ISO 8601', () {
    expect(syncTime(_at), _atJson);
  });

  test('transactionJson matches the /sync contract', () {
    expect(transactionJson(_transaction, [_item]), {
      'id': 't1',
      'receipt_no': 'INV-001',
      'business_date': '2026-12-11',
      'order_type': 'Delivery',
      'payment_method': 'qris_manual',
      'subtotal': 20000,
      'discount': 2000,
      'tax_name': 'PPN',
      'tax_rate_bp': 1100,
      'tax_inclusive': false,
      'tax_amount': 1980,
      'total': 29980,
      'received': 29980,
      'change_amount': 0,
      'status': 'void',
      'void_reason': 'salah input',
      'voided_at': _laterJson,
      'delivery_fee': 10000,
      'delivery_fee_charged': true,
      'delivery_courier': 'Gojek',
      'created_at': _atJson,
      'updated_at': _laterJson,
      'items': [
        {
          'id': 'i1',
          'product_id': 'p1',
          'product_name': 'Nasi Ayam',
          'price': 20000,
          'qty': 1,
          'line_total': 20000,
          'hpp': null,
          'created_at': _atJson,
          'updated_at': _laterJson,
        },
      ],
    });
  });

  test('categoryJson matches the contract', () {
    expect(categoryJson(_category), {
      'id': 'c1',
      'name': 'Makanan',
      'active': true,
      'created_at': _atJson,
      'updated_at': _laterJson,
      'deleted_at': null,
    });
  });

  test('productJson sends electricity_per_portion 0 and null hpp as null', () {
    expect(productJson(_product), {
      'id': 'p1',
      'category_id': 'c1',
      'name': 'Nasi Ayam',
      'sku': null,
      'price': 20000,
      'stock': -1,
      'min_stock': 5,
      'active': true,
      'hpp': null,
      'electricity_per_portion': 0,
      'created_at': _atJson,
      'updated_at': _laterJson,
      'deleted_at': null,
    });
  });

  test('settingsJson splits closed dates and drops invalid lines', () {
    expect(settingsJson(_settings('x\n2026-12-25\n')), {
      'work_days_per_week': 6,
      'closed_dates': ['2026-12-25'],
    });
    expect(settingsJson(_settings(''))['closed_dates'], isEmpty);
  });

  test('expenseJson keeps deleted_at and enum db values', () {
    expect(expenseJson(_expense), {
      'id': 'e1',
      'business_date': '2026-12-11',
      'category': 'Bahan',
      'item': 'Ayam',
      'note': null,
      'qty': 2,
      'amount': 2500000,
      'payment_source': 'non_cash',
      'cost_type': 'variable',
      'is_pln_bill': false,
      'created_at': _atJson,
      'updated_at': _laterJson,
      'deleted_at': _laterJson,
    });
  });

  test('json survives jsonEncode', () {
    expect(
      () => jsonEncode({
        'settings': settingsJson(_settings('2026-12-25')),
        'categories': [categoryJson(_category)],
        'products': [productJson(_product)],
        'transactions': [
          transactionJson(_transaction, [_item]),
        ],
        'expenses': [expenseJson(_expense)],
      }),
      returnsNormally,
    );
  });
}
