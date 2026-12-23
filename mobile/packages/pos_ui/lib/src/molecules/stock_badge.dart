import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../atoms/pos_badge.dart';

/// Status stok produk dengan warna solid.
class StockBadge extends StatelessWidget {
  final ProductView product;
  const StockBadge({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final p = product;
    final (label, tone) = !p.active
        ? ('Nonaktif', PosBadgeTone.neutral)
        : p.soldOut
        ? ('Habis', PosBadgeTone.danger)
        : p.lowStock
        ? ('Menipis', PosBadgeTone.warning)
        : ('Aman', PosBadgeTone.success);
    return PosBadge(label, tone: tone, solid: true);
  }
}
