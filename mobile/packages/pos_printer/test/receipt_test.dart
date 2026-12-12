import 'package:flutter_test/flutter_test.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_printer/pos_printer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const store = StoreSettings(
    storeName: 'Kopi Laris Cabang Pusat Yang Namanya Panjang Sekali',
    address: 'Jl. Merdeka No. 10, Bandung',
    phone: '0812-3456-7890',
    receiptFooter: 'Terima kasih, sampai jumpa lagi!',
    tax: TaxSettings(enabled: true, name: 'PPN', rateBp: 1100),
    userName: 'Rina',
  );

  for (final paper in PaperWidth.values) {
    test('every line fits ${paper.name} (${paper.chars} chars)', () {
      final s = store.copyWith(paper: paper);
      final lines = ReceiptLayout.build(trx: ReceiptLayout.sample(s), store: s);
      for (final l in lines) {
        expect(l.text.length, lessThanOrEqualTo(paper.chars), reason: l.text);
      }
      expect(lines.any((l) => l.text.startsWith('PPN 11%')), isTrue);
      expect(lines.any((l) => l.text.startsWith('Kembalian')), isTrue);
    });
  }

  test('copy is marked SALINAN and disabled tax hides the tax row', () {
    final s = store.copyWith(tax: const TaxSettings());
    final lines = ReceiptLayout.build(
      trx: ReceiptLayout.sample(s),
      store: s,
      copy: true,
    );
    expect(lines.any((l) => l.text.contains('*** SALINAN ***')), isTrue);
    expect(lines.any((l) => l.text.contains('PPN')), isFalse);
  });

  test('WhatsApp text is phone-friendly: short lines, bold total, one item per line', () {
    const s = StoreSettings(
      storeName: 'Kopi Laris',
      paper: PaperWidth.mm80,
      tax: TaxSettings(enabled: true, name: 'PPN', rateBp: 1100),
    );
    final trx = ReceiptLayout.sample(s);
    final text = ReceiptLayout.whatsappText(trx: trx, store: s, copy: true);
    final lines = text.split('\n');
    expect(lines.first, '*Kopi Laris*');
    expect(text, contains('*Struk ${trx.receiptNo}*'));
    expect(text, contains('_Salinan struk_'));
    expect(text, contains('1. Kopi Susu Gula Aren'));
    expect(text, contains('    2 x Rp22.000 = *Rp44.000*'));
    expect(text, contains('PPN 11%: '));
    expect(text, contains('*Total: ${formatRupiah(trx.total)}*'));
    expect(text, isNot(contains('```')));
    for (final l in lines) {
      expect(
        l.length,
        lessThanOrEqualTo(40),
        reason: l,
      ); // tidak patah di layar HP
    }
  });

  test('inclusive tax is labelled as included', () {
    final s = store.copyWith(
      tax: const TaxSettings(
        enabled: true,
        name: 'PB1',
        rateBp: 1000,
        inclusive: true,
      ),
    );
    final trx = ReceiptLayout.sample(s);
    final lines = ReceiptLayout.build(trx: trx, store: s);
    expect(lines.any((l) => l.text.startsWith('Termasuk PB1 10%')), isTrue);
    expect(trx.total, trx.subtotal);
  });

  test(
    'builder emits ESC/POS starting with ESC @ and ending with a cut',
    () async {
      final lines = ReceiptLayout.build(
        trx: ReceiptLayout.sample(store),
        store: store,
      );
      final bytes = await const ReceiptBuilder(paper: PaperWidth.mm58)
          .build(lines);
      expect(bytes.take(2), [0x1B, 0x40]);
      expect(bytes.length, greaterThan(200));
    },
  );

  test('diskon pesanan selalu tercetak di bawah subtotal', () {
    final trx = ReceiptLayout.sample(store);
    final lines = [
      for (final l in ReceiptLayout.build(
        trx: trx.copyWith(discount: 5000),
        store: store,
      ))
        l.text,
    ];
    final at = lines.indexWhere((l) => l.startsWith('Subtotal'));
    expect(lines[at + 1], allOf(startsWith('Diskon'), endsWith('-Rp5.000')));
    expect(
      ReceiptLayout.whatsappText(
        trx: trx.copyWith(discount: 5000),
        store: store,
      ),
      contains('Diskon: -Rp5.000'),
    );
    expect(
      ReceiptLayout.build(
        trx: trx,
        store: store,
      ).any((l) => l.text.startsWith('Diskon')),
      isFalse,
    );
  });

  test('potongan harga hanya tercetak bila opsinya nyala dan ada potongan', () {
    bool has(TransactionView t, StoreSettings s) =>
        ReceiptLayout.build(trx: t, store: s).any(
          (l) =>
              l.text.startsWith('Potongan harga') && l.text.endsWith('Rp6.000'),
        );
    final on = store.copyWith(showSavings: true);
    final trx = ReceiptLayout.sample(on);
    expect(has(trx, on), isTrue);
    expect(has(trx, store), isFalse);
    expect(
      ReceiptLayout.whatsappText(trx: trx, store: on),
      contains('Potongan harga Rp6.000'),
    );
    // Harga event yang lebih mahal bukan potongan.
    final up = trx.copyWith(
      items: [trx.items.first.copyWith(normalPrice: 20000)],
    );
    expect(
      ReceiptLayout.build(
        trx: up,
        store: on,
      ).any((l) => l.text.startsWith('Potongan')),
      isFalse,
    );
  });
}
