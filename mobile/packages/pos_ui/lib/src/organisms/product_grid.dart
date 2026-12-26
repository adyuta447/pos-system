import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../molecules/product_tile.dart';
import '../tokens/pos_breakpoints.dart';

/// Grid produk di layar kasir: 2 kolom, 1 kolom bila ruangnya sempit.
class ProductGrid extends StatelessWidget {
  final List<ProductView> products;
  final int Function(String productId) qtyOf;
  final ValueChanged<ProductView> onTap;
  const ProductGrid({
    super.key,
    required this.products,
    required this.qtyOf,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final phone = PosBreakpoints.isPhone(context);
    // Pita dan harga coret butuh tempat tambahan.
    var extent = products.any((p) => p.eventName != null) ? 124.0 : 104.0;
    // HP: tile ikut meninggi saat teks sistem diperbesar.
    if (phone) {
      extent = math.max(extent, MediaQuery.textScalerOf(context).scale(extent));
    }
    return LayoutBuilder(
      builder: (context, box) => GridView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          // Satu kolom bila dua kolom membuat tile lebih sempit dari 150.
          // HP 360 tetap dua kolom.
          crossAxisCount: box.maxWidth < (phone ? 300 : 316) ? 1 : 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          mainAxisExtent: extent,
        ),
        itemCount: products.length,
        itemBuilder: (_, i) {
          final p = products[i];
          return ProductTile(
            product: p,
            qty: qtyOf(p.id),
            onTap: () => onTap(p),
          );
        },
      ),
    );
  }
}
