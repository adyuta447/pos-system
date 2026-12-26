import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_core/pos_core.dart';

import '../../app/providers.dart';

final cartProvider = NotifierProvider<CartController, Cart>(CartController.new);

class CartController extends Notifier<Cart> {
  Map<String, EventPrice> _activePrices() => eventPricesAt(
    ref.read(priceEventsProvider).value ?? const [],
    ref.read(clockProvider)(),
  );

  void add(ProductView product) {
    // Harga dihitung ulang saat diketuk: layar bisa saja dibuka sejak sebelum event selesai.
    final p = withEventPrice(product, _activePrices());
    if (!p.active || p.soldOut) return;
    final qty = state.qtyOf(p.id);
    if (qty >= p.stock) return;
    if (qty == 0) {
      state = state.copyWith(
        // Diskon pesanan sebelumnya tidak boleh terbawa ke pesanan baru.
        discount: state.isEmpty ? null : state.discount,
        items: [
          ...state.items,
          CartItem(
            productId: p.id,
            name: p.name,
            price: p.price,
            normalPrice: p.normalPrice,
            qty: 1,
            stock: p.stock,
          ),
        ],
      );
    } else {
      setQty(p.id, qty + 1);
    }
    reprice();
  }

  /// Hitung ulang harga keranjang menurut jam sekarang. True bila total berubah.
  bool reprice() {
    final products = ref.read(productsProvider).value;
    if (products == null) return false;
    final before = state.subtotal;
    _sync(products);
    return state.subtotal != before;
  }

  @override
  Cart build() {
    ref.listen(settingsProvider, (_, next) {
      if (next.value case final s?) state = state.copyWith(tax: s.tax);
    });
    ref.listen(productsProvider, (_, next) {
      if (next.value case final products?) _sync(products);
    });
    ref.listen(priceEventsProvider, (_, _) => reprice());
    return Cart(
      tax: ref.read(settingsProvider).value?.tax ?? const TaxSettings(),
    );
  }

  void clear() => state = state.copyWith(
    items: const [],
    deliveryFee: null,
    deliveryCourier: null,
    discount: null,
  );

  /// Dipanggil saat checkout ditolak karena stok tidak cukup.
  void markOutOfStock(String productId) => state = state.copyWith(
    items: [
      for (final i in state.items)
        i.productId == productId ? i.copyWith(outOfStock: true) : i,
    ],
  );

  void remove(String productId) => state = state.copyWith(
    items: [...state.items.where((i) => i.productId != productId)],
  );

  void setDelivery(int? fee, String? courier) =>
      state = state.copyWith(deliveryFee: fee, deliveryCourier: courier);

  void setDiscount(Discount? discount) =>
      state = state.copyWith(discount: discount);

  /// Ongkir hanya untuk delivery: pindah tipe pesanan membuang isinya.
  void setOrderType(String type) => state = type == deliveryOrderType
      ? state.copyWith(orderType: type)
      : state.copyWith(
          orderType: type,
          deliveryFee: null,
          deliveryCourier: null,
        );

  void setQty(String productId, int qty) {
    if (qty <= 0) return remove(productId);
    state = state.copyWith(
      items: [
        for (final i in state.items)
          if (i.productId == productId)
            i.copyWith(qty: qty, outOfStock: qty > i.stock)
          else
            i,
      ],
    );
  }

  /// Produk diubah di halaman Produk: perbarui nama, harga, stok; buang yang dihapus atau nonaktif.
  void _sync(List<ProductView> products) {
    if (state.isEmpty) return;
    final active = _activePrices();
    final byId = {for (final p in products) p.id: withEventPrice(p, active)};
    state = state.copyWith(
      items: [
        for (final i in state.items)
          if (byId[i.productId] case final p? when p.active)
            i.copyWith(
              name: p.name,
              price: p.price,
              normalPrice: p.normalPrice,
              stock: p.stock,
              outOfStock: i.qty > p.stock,
            ),
      ],
    );
  }
}
