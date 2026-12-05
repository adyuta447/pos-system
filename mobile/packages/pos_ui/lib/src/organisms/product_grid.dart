import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../molecules/product_tile.dart';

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
    return LayoutBuilder(
      builder: (context, box) => GridView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          // Satu kolom bila dua kolom membuat tile lebih sempit dari 150.
          crossAxisCount: box.maxWidth < 316 ? 1 : 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          mainAxisExtent: 104,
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
