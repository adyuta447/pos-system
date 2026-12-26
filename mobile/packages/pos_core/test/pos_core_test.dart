import 'package:pos_core/pos_core.dart';
import 'package:test/test.dart';

void main() {
  test('formatRupiah uses dot thousands', () {
    expect(formatRupiah(0), 'Rp0');
    expect(formatRupiah(999), 'Rp999');
    expect(formatRupiah(1250000), 'Rp1.250.000');
    expect(formatRupiah(-6200), '-Rp6.200');
  });

  group('calculateTax', () {
    test('disabled tax adds nothing', () {
      expect(
        calculateTax(10000, const TaxSettings()),
        const TaxResult(subtotal: 10000, tax: 0, total: 10000),
      );
    });

    test('exclusive tax is added and rounded half up', () {
      const ppn = TaxSettings(enabled: true, rateBp: 1100);
      expect(calculateTax(10000, ppn).tax, 1100);
      expect(calculateTax(10000, ppn).total, 11100);
      // 12.345 * 11% = 1357.95 -> 1358
      expect(calculateTax(12345, ppn).tax, 1358);
      // 2.5% of 100 = 2.5 -> 3
      expect(
        calculateTax(100, const TaxSettings(enabled: true, rateBp: 250)).tax,
        3,
      );
    });

    test('inclusive tax is extracted from the price, total unchanged', () {
      const pb1 = TaxSettings(
        enabled: true,
        name: 'PB1',
        rateBp: 1000,
        inclusive: true,
      );
      final r = calculateTax(11000, pb1); // 11000 * 10/110 = 1000
      expect(r.tax, 1000);
      expect(r.total, 11000);
      expect(calculateTax(10000, pb1).tax, 909); // 909.09
    });
  });

  test('rates round-trip with up to 2 decimals', () {
    expect(parseRate('11'), 1100);
    expect(parseRate('11,5'), 1150);
    expect(parseRate('11.25'), 1125);
    expect(parseRate('0'), 0);
    expect(parseRate('11,255'), isNull);
    expect(parseRate('101'), isNull);
    expect(parseRate('abc'), isNull);
    expect(formatRate(1100), '11');
    expect(formatRate(1150), '11,5');
    expect(formatRate(1125), '11,25');
    expect(formatRate(1105), '11,05');
  });

  test('cart totals follow the tax settings', () {
    const cart = Cart(
      items: [
        CartItem(productId: 'a', name: 'A', price: 22000, qty: 2, stock: 10),
        CartItem(productId: 'b', name: 'B', price: 18000, qty: 1, stock: 10),
      ],
      tax: TaxSettings(enabled: true, rateBp: 1000),
    );
    expect(cart.subtotal, 62000);
    expect(cart.totals.tax, 6200);
    expect(cart.total, 68200);
    expect(cart.itemCount, 3);
    expect(cart.qtyOf('a'), 2);
  });

  test('stock flags use the per-product minimum', () {
    const p = ProductView(
      id: '1',
      name: 'A',
      price: 1,
      categoryId: 'c',
      stock: 3,
      minStock: 5,
    );
    expect(p.lowStock, isTrue);
    expect(p.copyWith(stock: 0).soldOut, isTrue);
    expect(p.copyWith(stock: 0).lowStock, isFalse);
    expect(p.copyWith(stock: 6).lowStock, isFalse);
  });

  test('whatsappUri normalizes Indonesian numbers and encodes the message', () {
    expect(normalizeWhatsappNumber('0812-3456-7890'), '6281234567890');
    expect(normalizeWhatsappNumber('+62 812 3456 7890'), '6281234567890');
    expect(normalizeWhatsappNumber('81234567890'), '6281234567890');
    expect(normalizeWhatsappNumber(''), isNull);
    expect(normalizeWhatsappNumber('123'), isNull);
    expect(
      whatsappUri('0812-3456-7890', 'Total Rp1.000\nTerima kasih').toString(),
      'https://wa.me/6281234567890?text=Total%20Rp1.000%0ATerima%20kasih',
    );
    expect(whatsappUri('', 'x'), isNull);
  });

  test('whatsappContacts groups by number, newest first, counts receipts', () {
    WhatsappMessageView m(String phone, int day, WhatsappKind kind) =>
        WhatsappMessageView(
          id: '$phone$day',
          phone: phone,
          kind: kind,
          message: 'x',
          sentAt: DateTime(2026, 11, day),
        );
    final contacts = whatsappContacts([
      m('6281111111111', 1, WhatsappKind.receipt),
      m('6282222222222', 2, WhatsappKind.receipt),
      m('6281111111111', 3, WhatsappKind.receipt),
      m('6282222222222', 4, WhatsappKind.broadcast),
    ]);
    expect(contacts.map((c) => (c.phone, c.receipts)), [
      ('6282222222222', 1),
      ('6281111111111', 2),
    ]);
    expect(contacts.first.lastSentAt, DateTime(2026, 11, 4));
    expect(displayPhone('6281111111111'), '0811-1111-1111');
    expect(displayPhone('6281234567'), '0812-3456-7');
  });

  test('diskon memotong subtotal sebelum pajak, ongkir tetap utuh', () {
    const cart = Cart(
      items: [
        CartItem(productId: 'a', name: 'A', price: 20000, qty: 2, stock: 9),
      ],
      tax: TaxSettings(enabled: true, rateBp: 1000),
      orderType: deliveryOrderType,
      deliveryFee: 5000,
    );
    Cart cut(BatchMode mode, int value) =>
        cart.copyWith(discount: (mode: mode, value: value));
    final percent = cut(BatchMode.cutPercent, 25);
    expect(percent.subtotal, 40000);
    expect(percent.discountAmount, 10000);
    expect(percent.totals.tax, 3000);
    expect(percent.total, 38000); // 30.000 + 3.000 + 5.000
    expect(cut(BatchMode.cutAmount, 4000).discountAmount, 4000);
    // Item dikurangi setelah diskon diisi: diskon tidak pernah melebihi subtotal.
    final over = cut(BatchMode.cutAmount, 90000);
    expect((over.discountAmount, over.total), (40000, 5000));
    expect(cart.discountAmount, 0);
  });

  test('spreadDiscount: jumlahnya tepat dan tidak ada baris minus', () {
    for (final (lines, discount) in [
      ([10000, 10000, 10000], 10000),
      ([1, 1, 1], 2),
      ([0, 333, 667], 999),
      ([5000], 5000),
    ]) {
      final net = spreadDiscount(lines, discount);
      final total = lines.reduce((a, b) => a + b);
      expect(net.reduce((a, b) => a + b), total - discount);
      expect(net.every((n) => n >= 0), isTrue, reason: '$net');
    }
    expect(spreadDiscount([0, 0], 0), [0, 0]);
  });

  group('SalesReport', () {
    TransactionView trx(
      DateTime at,
      List<TransactionItemView> items, {
      PaymentMethod method = PaymentMethod.cash,
      String orderType = 'Dine in',
      bool voided = false,
    }) {
      final total = items.fold(0, (s, i) => s + i.lineTotal);
      return TransactionView(
        id: '$at',
        receiptNo: 'INV',
        createdAt: at,
        method: method,
        orderType: orderType,
        items: items,
        subtotal: total,
        taxName: '',
        taxRateBp: 0,
        taxInclusive: false,
        taxAmount: 0,
        total: total,
        received: total,
        status: voided ? TransactionStatus.voided : TransactionStatus.completed,
      );
    }

    const kopi = TransactionItemView(
      productId: 'k',
      name: 'Kopi',
      price: 10000,
      qty: 1,
    );
    const teh = TransactionItemView(
      productId: 't',
      name: 'Teh',
      price: 5000,
      qty: 3,
    );
    final day = DateTime(2026, 11, 22);
    final trxs = [
      trx(day.add(const Duration(hours: 9)), [kopi]),
      trx(
        day.add(const Duration(hours: 11, minutes: 30)),
        [kopi, teh],
        method: PaymentMethod.qrisManual,
        orderType: 'Take away',
      ),
      trx(day.add(const Duration(hours: 10)), [teh], voided: true),
    ];

    test('one day: totals skip void, bars per opening hour', () {
      final r = SalesReport.build(trxs, from: day, to: day);
      expect(r.sales, 35000);
      expect(r.count, 2);
      expect(r.voidCount, 1);
      expect(r.average, 17500);
      expect(r.byMethod, {
        PaymentMethod.cash: 10000,
        PaymentMethod.qrisManual: 25000,
      });
      expect(r.byOrderType, {
        'Dine in': 10000,
        'Take away': 25000,
        'Delivery': 0,
      });
      expect(r.hourly, isTrue);
      expect(r.bars.map((b) => (b.start.hour, b.amount)), [
        (9, 10000),
        (10, 0),
        (11, 25000),
      ]);
      expect(r.topProducts.first, (name: 'Teh', qty: 3, amount: 15000));
      expect(r.topProducts.length, 2);
    });

    test('top: dibatasi, atau null = semua produk', () {
      expect(SalesReport.build(trxs, from: day, to: day, top: 1).topProducts, [
        (name: 'Teh', qty: 3, amount: 15000),
      ]);
      expect(
        SalesReport.build(trxs, from: day, to: day, top: null).topProducts,
        hasLength(2),
      );
    });

    test('range: one bar per day, empty days included', () {
      final r = SalesReport.build(
        trxs,
        from: day.subtract(const Duration(days: 2)),
        to: day,
      );
      expect(r.hourly, isFalse);
      expect(r.bars.map((b) => b.amount), [0, 0, 35000]);
      expect(SalesReport.build(const [], from: day, to: day).bars, isEmpty);
    });
  });
}
