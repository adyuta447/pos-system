import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/license/license.dart';
import '../../app/license/license_controller.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import 'cart_controller.dart';
import 'delivery_fields.dart';
import 'discount_dialog.dart';
import 'license_lock_panel.dart';

/// Menghubungkan [CartPanel] ke [cartProvider].
class ConnectedCartPanel extends ConsumerWidget {
  const ConnectedCartPanel({super.key, this.onPaid});

  /// Dipanggil setelah halaman bayar ditutup dengan keranjang sudah kosong.
  final VoidCallback? onPaid;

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
      onEditDiscount: () => showPosDialog<void>(
        context: context,
        builder: (_) => const DiscountDialog(),
      ),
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
                : () async {
                    notifier.reprice();
                    await context.push('/bayar');
                    if (context.mounted && ref.read(cartProvider).isEmpty) {
                      onPaid?.call();
                    }
                  },
          ),
        ),
      ],
    );
  }
}

/// HP: bar keranjang di bawah grid; keranjang dibuka sebagai lembar setinggi layar.
class _CartBar extends ConsumerWidget {
  const _CartBar();

  void _open(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 4, right: 12),
                child: IconButton(
                  tooltip: 'Tutup keranjang',
                  onPressed: () => Navigator.pop(sheet),
                  icon: const Icon(LucideIcons.x),
                  color: PosColors.ink,
                ),
              ),
            ),
            Expanded(
              child: ConnectedCartPanel(onPaid: () => Navigator.pop(sheet)),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    if (cart.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  '${cart.itemCount} item · ${formatRupiah(cart.total)}',
                  style: PosText.bodyStrong,
                ),
              ),
              PosButton.secondary(
                label: 'Lihat keranjang',
                icon: LucideIcons.shoppingCart,
                size: PosButtonSize.md,
                onPressed: () => _open(context),
              ),
            ],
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
    final prices = eventPricesAt(
      ref.watch(priceEventsProvider).value ?? const [],
      ref.read(clockProvider)(),
    );
    final sellable = [
      for (final p in sellableProducts(all, categories, allSubs))
        withEventPrice(p, prices),
    ];
    final current = categories.where((c) => c.id == categoryId).firstOrNull;
    final subs = activeSubcategoriesOf(current?.id, allSubs);
    final subCurrent = subs.where((s) => s.id == subcategoryId).firstOrNull;
    final visible = filterCatalog(
      sellable,
      categoryId: categoryId,
      subcategoryId: subCurrent?.id,
      query: query,
    );

    final phone = PosBreakpoints.isPhone(context);
    return Padding(
      padding: phone
          ? const EdgeInsets.fromLTRB(16, 12, 16, 0)
          : const EdgeInsets.fromLTRB(24, 20, 24, 0),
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
          SizedBox(height: phone ? 12 : 20),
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
                    illustration: PosIllustration.productEmpty,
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
    final license = ref.watch(licenseStatusProvider);
    if (license != null && license != LicenseStatus.active) {
      return LicenseLockPanel(status: license);
    }
    final catalog = _Catalog(
      categoryId: _categoryId,
      subcategoryId: _subcategoryId,
      query: _query,
      onCategory: (id) => setState(() {
        _categoryId = id;
        _subcategoryId = null;
      }),
      onSubcategory: (id) => setState(() => _subcategoryId = id),
    );
    return SplitLayout(
      header: _KasirHeader(onSearch: (v) => setState(() => _query = v)),
      left: PosBreakpoints.isPhone(context)
          ? Column(
              children: [
                Expanded(child: catalog),
                const _CartBar(),
              ],
            )
          : catalog,
      right: const ConnectedCartPanel(),
    );
  }
}
