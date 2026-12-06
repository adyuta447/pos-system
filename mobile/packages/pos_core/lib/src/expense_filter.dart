import 'bep.dart';
import 'models.dart';

/// Menyaring biaya menurut jenis dan sumber kas. `null` = semua.
/// Urutan input dipertahankan.
List<ExpenseView> filterExpenses(
  List<ExpenseView> expenses, {
  CostType? costType,
  ExpensePaymentSource? source,
}) => [
  for (final e in expenses)
    if ((costType == null || e.costType == costType) &&
        (source == null || e.source == source))
      e,
];
