import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../molecules/qty_stepper.dart';
import '../molecules/totals_summary.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';

class CartPanel extends StatelessWidget {
  final Cart cart;
  final void Function(String productId, int qty) onQtyChanged;
  final ValueChanged<String> onRemove;
  final Widget? header;

  /// Buka isian diskon; null menyembunyikan tombolnya.
  final VoidCallback? onEditDiscount;
  final List<Widget> actions;
  const CartPanel({
    super.key,
    required this.cart,
    required this.onQtyChanged,
    required this.onRemove,
    this.header,
    this.onEditDiscount,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final totals = cart.totals;
    return Column(
      children: [
        // Header dan daftar item digulir bersama: di layar pendek (landscape) header yang tinggi
        // (mis. isian ongkir) tidak menghabiskan ruang daftar.
        Expanded(
          child: CustomScrollView(
            slivers: [
              if (header case final h?) SliverToBoxAdapter(child: h),
              if (cart.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Keranjang masih kosong.\nKetuk produk untuk menambahkan.',
                        textAlign: TextAlign.center,
                        style: PosText.bodyMuted.copyWith(height: 1.5),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: cart.items.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (_, i) {
                      final item = cart.items[i];
                      return _CartLine(
                        item: item,
                        onMinus: () => item.qty <= 1
                            ? onRemove(item.productId)
                            : onQtyChanged(item.productId, item.qty - 1),
                        onPlus: item.qty < item.stock
                            ? () => onQtyChanged(item.productId, item.qty + 1)
                            : null,
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              TotalsSummary(
                subtotal: cart.subtotal,
                discount: cart.discountAmount,
                onEditDiscount: cart.isEmpty ? null : onEditDiscount,
                taxLabel: cart.taxLabel,
                tax: totals.tax,
                total: cart.total,
                deliveryFee: cart.orderType == deliveryOrderType
                    ? cart.deliveryCharge
                    : null,
              ),
              for (final a in actions) ...[const SizedBox(height: 12), a],
            ],
          ),
        ),
      ],
    );
  }
}

class _CartLine extends StatelessWidget {
  final CartItem item;
  final VoidCallback onMinus;
  final VoidCallback? onPlus;
  const _CartLine({
    required this.item,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(item.name, style: PosText.itemName)),
              Text(
                formatRupiah(item.lineTotal),
                style: PosText.price.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (item.outOfStock)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Stok kurang, sisa ${item.stock}',
                style: PosText.caption.copyWith(
                  color: PosColors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: '${item.qty} × ${formatRupiah(item.price)}',
                    children: [
                      if (item.normalPrice case final normal?
                          when normal != item.price) ...[
                        const TextSpan(text: '  '),
                        TextSpan(
                          text: formatRupiah(normal),
                          style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                  style: PosText.subtitle,
                ),
              ),
              QtyStepper(qty: item.qty, onMinus: onMinus, onPlus: onPlus),
            ],
          ),
        ],
      ),
    );
  }
}
