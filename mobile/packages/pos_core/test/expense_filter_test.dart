import 'package:pos_core/pos_core.dart';
import 'package:test/test.dart';

void main() {
  ExpenseView e(
    String id,
    CostType type,
    ExpensePaymentSource source, {
    bool pln = false,
  }) => ExpenseView(
    id: id,
    category: 'Operasional',
    amount: 1000,
    source: source,
    createdAt: DateTime(2026, 12, 7),
    costType: type,
    isPlnBill: pln,
  );

  final a = e('a', CostType.fixed, ExpensePaymentSource.cash);
  final b = e('b', CostType.variable, ExpensePaymentSource.cash);
  final c = e('c', CostType.variable, ExpensePaymentSource.nonCash);
  final d = e('d', CostType.fixed, ExpensePaymentSource.nonCash, pln: true);
  final all = [a, b, c, d];
  List<String> ids(List<ExpenseView> l) => [for (final x in l) x.id];

  test('tanpa filter mengembalikan semua dengan urutan terjaga', () {
    expect(ids(filterExpenses(all)), ['a', 'b', 'c', 'd']);
  });

  test('filter jenis biaya', () {
    expect(ids(filterExpenses(all, costType: CostType.variable)), ['b', 'c']);
  });

  test('filter sumber kas', () {
    expect(
      ids(filterExpenses(all, source: ExpensePaymentSource.nonCash)),
      ['c', 'd'],
    );
  });

  test('kedua filter berlaku bersamaan', () {
    expect(
      ids(
        filterExpenses(
          all,
          costType: CostType.variable,
          source: ExpensePaymentSource.cash,
        ),
      ),
      ['b'],
    );
  });

  test('tagihan PLN ikut biaya tetap', () {
    expect(ids(filterExpenses(all, costType: CostType.fixed)), ['a', 'd']);
  });

  test('daftar kosong tetap kosong', () {
    expect(filterExpenses(const []), isEmpty);
  });
}
