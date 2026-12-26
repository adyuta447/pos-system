import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../atoms/price_text.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_spacing.dart';
import '../tokens/pos_theme.dart';
import '../tokens/pos_text.dart';

class ProductTile extends StatelessWidget {
  final ProductView product;
  final int qty;
  final VoidCallback onTap;
  const ProductTile({
    super.key,
    required this.product,
    this.qty = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = product;
    final selected = qty > 0;
    final fg = p.soldOut ? PosColors.muted : PosColors.ink;
    final radius = BorderRadius.circular(PosRadius.xl);
    return Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: posRaised(
          radius: PosRadius.xl,
          color: p.soldOut ? PosColors.background : null,
          border: selected ? context.brand : PosColors.line,
          borderWidth: selected ? 1.5 : 1,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: p.soldOut ? null : onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (p.eventName != null)
                Positioned(
                  top: 0,
                  right: 0,
                  left: 14,
                  child: Align(
                    alignment: Alignment.topRight,
                    child: _Ribbon(eventEndLabel(p.eventEndAt)),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  14,
                  p.eventName == null ? 14 : 24,
                  14,
                  p.eventName == null ? 14 : 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: PosText.itemName.copyWith(color: fg),
                          ),
                        ),
                        if (selected) _QtyDot(qty),
                      ],
                    ),
                    const Spacer(),
                    if (p.normalPrice case final normal? when normal != p.price)
                      Text(
                        formatRupiah(normal),
                        style: PosText.caption.copyWith(
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    Row(
                      children: [
                        PriceText(
                          p.price,
                          style: PosText.price.copyWith(color: fg),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          // Mengecil di tile sempit, tidak dipotong "...".
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              p.soldOut
                                  ? 'Habis'
                                  : p.lowStock
                                  ? 'Sisa ${p.stock}'
                                  : 'Stok ${p.stock}',
                              maxLines: 1,
                              style: PosText.caption.copyWith(
                                color: p.soldOut
                                    ? PosColors.red
                                    : p.lowStock
                                    ? PosColors.amber
                                    : PosColors.muted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pita sudut: kapan harga event berakhir.
class _Ribbon extends StatelessWidget {
  final String label;
  const _Ribbon(this.label);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: PosColors.red,
      borderRadius: const BorderRadius.only(
        topRight: Radius.circular(PosRadius.xl - 1),
        bottomLeft: Radius.circular(10),
      ),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        maxLines: 1,
        style: PosText.caption.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: PosColors.surface,
        ),
      ),
    ),
  );
}

class _QtyDot extends StatelessWidget {
  final int qty;
  const _QtyDot(this.qty);

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      height: 22,
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.brand,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        '$qty',
        style: PosText.caption.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: context.onBrand,
        ),
      ),
    );
  }
}
