import 'package:pos_core/pos_core.dart';
import 'package:test/test.dart';

void main() {
  final start = DateTime(2026, 12, 10, 8);
  final end = DateTime(2026, 12, 12, 22);
  PriceEventRule rule(
    String id, {
    DateTime? endAt,
    DateTime? updatedAt,
    int price = 9000,
  }) => PriceEventRule(
    id: id,
    name: id,
    startAt: start,
    endAt: endAt,
    updatedAt: updatedAt ?? start,
    prices: {'p': price},
  );

  test('isActiveAt: awal inklusif, akhir eksklusif, tanpa akhir', () {
    final e = rule('a', endAt: end);
    const tick = Duration(seconds: 1);
    expect(isActiveAt(e, start.subtract(tick)), isFalse);
    expect(isActiveAt(e, start), isTrue);
    expect(isActiveAt(e, end.subtract(tick)), isTrue);
    expect(isActiveAt(e, end), isFalse);
    expect(isActiveAt(rule('b'), DateTime(2030)), isTrue);
  });

  test('eventStatusAt: terjadwal, aktif, selesai', () {
    final e = rule('a', endAt: end);
    const tick = Duration(seconds: 1);
    expect(eventStatusAt(e, start.subtract(tick)), PriceEventStatus.scheduled);
    expect(eventStatusAt(e, start), PriceEventStatus.active);
    expect(eventStatusAt(e, end), PriceEventStatus.ended);
  });

  test('tumpang tindih: yang terakhir disimpan menang', () {
    final lama = rule('lama', price: 8000);
    final baru = rule(
      'baru',
      price: 7000,
      updatedAt: start.add(const Duration(hours: 1)),
    );
    for (final list in [
      [lama, baru],
      [baru, lama],
    ]) {
      expect(eventPricesAt(list, start)['p']!.price, 7000);
    }
    expect(eventPricesAt([lama], DateTime(2026)), isEmpty);
  });

  test('applyBatch: tiap mode, .5 dibulatkan ke atas, tidak minus', () {
    int run(BatchMode m, int normal, int v) =>
        applyBatch(normalPrice: normal, mode: m, value: v);
    expect(run(BatchMode.newPrice, 10000, 8500), 8500);
    expect(run(BatchMode.cutPercent, 10000, 15), 8500);
    expect(run(BatchMode.cutPercent, 1005, 50), 503);
    expect(run(BatchMode.cutPercent, 10000, 150), 0);
    expect(run(BatchMode.cutAmount, 10000, 2500), 7500);
    expect(run(BatchMode.cutAmount, 10000, 12000), 0);
  });

  test('withEventPrice aman diulang dan kembali ke harga normal', () {
    const p = ProductView(id: 'p', name: 'Kopi', price: 10000, categoryId: 'c');
    final active = eventPricesAt([rule('a', endAt: end)], start);
    final twice = withEventPrice(withEventPrice(p, active), active);
    expect(
      (twice.price, twice.normalPrice, twice.eventEndAt),
      (9000, 10000, end),
    );
    expect(withEventPrice(twice, const {}), p);
  });

  test('label pita', () {
    expect(eventEndLabel(end), 's/d 12 Des 22:00');
    expect(eventEndLabel(null), 'Harga event');
  });
}
