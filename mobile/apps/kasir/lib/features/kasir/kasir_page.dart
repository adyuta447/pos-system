import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import '../laporan/laporan_bep_page.dart';
import 'cart_controller.dart';
import 'delivery_fields.dart';

/// Menghubungkan [CartPanel] ke [cartProvider].
class ConnectedCartPanel extends ConsumerWidget {
  const ConnectedCartPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);
    final blocked = cart.items.any((i) => i.outOfStock);
    final needsCourier =
        cart.orderType == deliveryOrderType &&
        (cart.deliveryCourier == null || cart.deliveryFee == null);
    return CartPanel(
      cart: cart,
      onQtyChanged: notifier.setQty,
      onRemove: notifier.remove,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pesanan baru', style: PosText.title),
                      const SizedBox(height: 2),
                      Text('${cart.itemCount} item', style: PosText.subtitle),
                    ],
                  ),
                ),
                if (!cart.isEmpty)
                  PosButton.ghost(
                    label: 'Kosongkan',
                    size: PosButtonSize.sm,
                    onPressed: notifier.clear,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: PosSegmented(
                labels: orderTypes,
                selected: orderTypes.indexOf(cart.orderType),
                onChanged: (i) => notifier.setOrderType(orderTypes[i]),
              ),
            ),
            if (cart.orderType == deliveryOrderType) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: DeliveryFields(
                  fee: cart.deliveryFee,
                  courier: cart.deliveryCourier,
                  onChanged: notifier.setDelivery,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        PermissionGate(
          permission: Permission.processSale,
          child: PosButton.primary(
            label: cart.isEmpty ? 'Bayar' : 'Bayar ${formatRupiah(cart.total)}',
            expand: true,
            onPressed: cart.isEmpty || blocked || needsCourier
                ? null
                : () => context.push('/bayar'),
          ),
        ),
      ],
    );
  }
}

/// Layar kasir landscape: grid produk kiri, keranjang kanan.
class KasirPage extends ConsumerStatefulWidget {
  const KasirPage({super.key});

  @override
  ConsumerState<KasirPage> createState() => _KasirPageState();
}

class _Catalog extends ConsumerWidget {
  final String? categoryId;
  final String? subcategoryId;
  final String query;
  final ValueChanged<String?> onCategory;
  final ValueChanged<String?> onSubcategory;
  const _Catalog({
    required this.categoryId,
    required this.subcategoryId,
    required this.query,
    required this.onCategory,
    required this.onSubcategory,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(productsProvider).value ?? const <ProductView>[];
    final categories =
        (ref.watch(categoriesProvider).value ?? const <CategoryView>[])
            .where((c) => c.active)
            .toList();
    final allSubs =
        ref.watch(subcategoriesProvider).value ?? const <SubcategoryView>[];
    final sellable = sellableProducts(all, categories, allSubs);
    final current = categories.where((c) => c.id == categoryId).firstOrNull;
    final subs = activeSubcategoriesOf(current?.id, allSubs);
    final subCurrent = subs.where((s) => s.id == subcategoryId).firstOrNull;
    final visible = filterCatalog(
      sellable,
      categoryId: categoryId,
      subcategoryId: subCurrent?.id,
      query: query,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CategoryFilterBar(
            categories: categories,
            products: sellable,
            selectedId: current?.id,
            onSelected: onCategory,
          ),
          if (current != null && subs.isNotEmpty) ...[
            const SizedBox(height: 12),
            SubcategoryFilterBar(
              categoryName: current.name,
              subcategories: subs,
              products: sellable
                  .where((p) => p.categoryId == current.id)
                  .toList(),
              selectedId: subCurrent?.id,
              onSelected: onSubcategory,
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                subCurrent?.name ?? current?.name ?? 'Semua produk',
                style: PosText.heading,
              ),
              const SizedBox(width: 8),
              Text('${visible.length} item', style: PosText.bodyMuted),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: visible.isEmpty
                ? EmptyState(
                    title: all.isEmpty
                        ? 'Belum ada produk'
                        : 'Produk tidak ditemukan',
                    message: all.isEmpty
                        ? 'Tambah dulu di menu Produk.'
                        : 'Coba kata kunci atau kategori lain.',
                  )
                : _Grid(products: visible),
          ),
        ],
      ),
    );
  }
}

/// Terpisah supaya hanya grid yang membaca jumlah per produk dari keranjang.
class _Grid extends ConsumerWidget {
  final List<ProductView> products;
  const _Grid({required this.products});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bangun ulang hanya saat isi keranjang berubah, bukan saat ongkir/jenis pesanan diketik.
    ref.watch(cartProvider.select((c) => c.items));
    return ProductGrid(
      products: products,
      qtyOf: ref.read(cartProvider).qtyOf,
      onTap: ref.read(cartProvider.notifier).add,
    );
  }
}

class _KasirHeader extends ConsumerWidget {
  final ValueChanged<String> onSearch;
  const _KasirHeader({required this.onSearch});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).value ?? const StoreSettings();
    return PageHeader(
      title: s.storeName.isEmpty ? 'Kasir' : s.storeName,
      subtitle: formatDate(DateTime.now()),
      trailing: [
        DailyBepCard(onTap: () => context.go('/laporan-bep')),
        SearchField(hint: 'Cari produk atau SKU…', onChanged: onSearch),
      ],
    );
  }
}

class _KasirPageState extends ConsumerState<KasirPage> {
  String? _categoryId;
  String? _subcategoryId;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return SplitLayout(
      header: _KasirHeader(onSearch: (v) => setState(() => _query = v)),
      left: _Catalog(
        categoryId: _categoryId,
        subcategoryId: _subcategoryId,
        query: _query,
        onCategory: (id) => setState(() {
          _categoryId = id;
          _subcategoryId = null;
        }),
        onSubcategory: (id) => setState(() => _subcategoryId = id),
      ),
      right: const ConnectedCartPanel(),
    );
  }
}
