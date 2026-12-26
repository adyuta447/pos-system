import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/images.dart';
import '../../app/permission_gate.dart';
import '../../app/providers.dart';
import 'category_dialog.dart';
import 'event_harga_page.dart';
import 'hpp_form.dart';
import 'product_form.dart';
import 'stock_dialog.dart';

class ProdukPage extends ConsumerStatefulWidget {
  const ProdukPage({super.key});

  @override
  ConsumerState<ProdukPage> createState() => _ProdukPageState();
}

class _MovementRow extends StatelessWidget {
  final StockMovementView movement;
  const _MovementRow({required this.movement});

  @override
  Widget build(BuildContext context) {
    final m = movement;
    final change = m.qtyChange > 0 ? '+${m.qtyChange}' : '${m.qtyChange}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.type.label,
                  style: PosText.body.copyWith(fontWeight: FontWeight.w500),
                ),
                Text(
                  [formatCompactDateTime(m.createdAt), ?m.note].join('\n'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PosText.caption,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                change,
                style: PosText.bodyStrong.copyWith(
                  color: m.qtyChange < 0 ? PosColors.red : PosColors.green,
                ),
              ),
              Text('sisa ${m.stockAfter}', style: PosText.caption),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Makanan › Siap Saji"; subkategori nonaktif diberi tanda supaya pemilik tahu
/// kenapa produk itu tidak muncul di kasir.
String _categoryLabel(ProductView p, List<SubcategoryView> subs) {
  if (p.subcategoryId == null) return p.categoryName;
  final inactive = subs.any((s) => s.id == p.subcategoryId && !s.active);
  return '${p.categoryName} › ${p.subcategoryName}${inactive ? ' (nonaktif)' : ''}';
}

class _ProductDetail extends ConsumerWidget {
  final ProductView product;
  final VoidCallback onClose;
  const _ProductDetail({required this.product, required this.onClose});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = product;
    final movements =
        ref.watch(movementsProvider(p.id)).value ?? const <StockMovementView>[];
    final repo = ref.read(catalogRepositoryProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kepala, ringkasan, dan riwayat stok digulir bersama: di layar landscape pendek riwayat
        // tidak tinggal satu baris. Tombol aksi tetap di bawah.
        Expanded(
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Row(
                  children: [
                    if (fileImage(p.photoPath) case final img?) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image(
                          image: img,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: PosText.title),
                          const SizedBox(height: 2),
                          Text(
                            [
                              _categoryLabel(
                                p,
                                ref.watch(subcategoriesProvider).value ??
                                    const [],
                              ),
                              if (p.sku != null) 'SKU ${p.sku}',
                            ].join(', '),
                            style: PosText.subtitle,
                          ),
                        ],
                      ),
                    ),
                    // HP: tombol kembali di header sudah menutup rincian.
                    if (!PosBreakpoints.isPhone(context))
                      IconButton(
                        tooltip: 'Tutup detail',
                        onPressed: onClose,
                        icon: const Icon(LucideIcons.x, size: 20),
                        color: PosColors.ink,
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  spacing: 8,
                  children: [
                    SummaryRow('Harga', formatRupiah(p.price)),
                    switch (p.hpp) {
                      final h? => Column(
                        spacing: 8,
                        children: [
                          SummaryRow('Modal', formatRupiah(h)),
                          SummaryRow(
                            'Untung/porsi',
                            formatRupiah(p.price - h),
                            valueColor: p.price - h <= 0 ? PosColors.red : null,
                          ),
                        ],
                      ),
                      null => Row(
                        children: [
                          Text('Modal', style: PosText.bodyMuted),
                          const Spacer(),
                          const PosBadge(
                            'Belum ada modal',
                            tone: PosBadgeTone.warning,
                            solid: true,
                          ),
                        ],
                      ),
                    },
                    PermissionGate(
                      permission: Permission.manageProducts,
                      child: PosButton(
                        label: p.hpp == null ? 'Atur modal' : 'Ubah modal',
                        icon: LucideIcons.calculator,
                        variant: p.hpp == null
                            ? PosButtonVariant.primary
                            : PosButtonVariant.secondary,
                        size: PosButtonSize.sm,
                        expand: true,
                        onPressed: () => showHppForm(context, ref, p),
                      ),
                    ),
                    SummaryRow('Stok', '${p.stock}'),
                    SummaryRow('Batas minimum', '${p.minStock}'),
                    if (p.updatedAt case final at?)
                      SummaryRow('Diubah', formatCompactDateTime(at)),
                    Row(
                      children: [
                        Text('Status', style: PosText.bodyMuted),
                        const Spacer(),
                        StockBadge(product: p),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Text('Riwayat stok', style: PosText.heading),
              ),
              for (final (i, m) in movements.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      if (i > 0) const Divider(),
                      _MovementRow(movement: m),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const Divider(),
        PermissionGate(
          permission: Permission.manageProducts,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              spacing: 8,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: PosButton.secondary(
                        label: 'Edit',
                        size: PosButtonSize.sm,
                        onPressed: () => showPosDialog<String>(
                          context: context,
                          builder: (_) => ProductForm(product: p),
                        ),
                      ),
                    ),
                    Expanded(
                      child: PermissionGate(
                        permission: Permission.manageStock,
                        child: PosButton.secondary(
                          label: 'Ubah stok',
                          size: PosButtonSize.sm,
                          expand: true,
                          onPressed: () => showPosDialog<void>(
                            context: context,
                            builder: (_) => StockDialog(product: p),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: PosButton.ghost(
                        label: p.active ? 'Nonaktifkan' : 'Aktifkan',
                        size: PosButtonSize.sm,
                        onPressed: () => repo.setProductActive(p.id, !p.active),
                      ),
                    ),
                    Expanded(
                      child: PosButton.danger(
                        label: 'Hapus',
                        size: PosButtonSize.sm,
                        onPressed: () => _delete(context, ref),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirm(
      context,
      title: 'Hapus ${product.name}?',
      message: product.hasSales
          ? 'Produk hilang dari daftar dan kasir. Riwayat transaksi dan laporannya '
                'tetap aman.'
          : 'Produk hilang dari daftar dan kasir.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!ok) return;
    try {
      await ref.read(catalogRepositoryProvider).deleteProduct(product.id);
    } on Exception catch (e) {
      if (context.mounted) {
        await showNotice(
          context,
          title: 'Produk gagal dihapus',
          message: '$e',
          error: true,
        );
      }
    }
  }
}

class _ProdukPageState extends ConsumerState<ProdukPage> {
  String _query = '';
  String? _categoryId; // null = Semua
  String? _subcategoryId;
  String? _selectedId;

  @override
  Widget build(BuildContext context) => PhoneFab(
    fab: PermissionGate(
      permission: Permission.manageProducts,
      child: PosFab(label: 'Tambah', onPressed: _add),
    ),
    child: _content(context),
  );

  Widget _content(BuildContext context) {
    final products = ref.watch(productsProvider).value ?? const <ProductView>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <CategoryView>[];
    final allSubs =
        ref.watch(subcategoriesProvider).value ?? const <SubcategoryView>[];
    final currentCategory = categories
        .where((c) => c.id == _categoryId)
        .firstOrNull;
    final subs = activeSubcategoriesOf(_categoryId, allSubs);
    final subCurrent = subs.where((s) => s.id == _subcategoryId).firstOrNull;
    final visible = filterCatalog(
      products,
      categoryId: _categoryId,
      subcategoryId: subCurrent?.id,
      query: _query,
      matchCategoryNames: true,
    );
    final selected = products.where((p) => p.id == _selectedId).firstOrNull;
    // Layar kecil + detail terbuka: kolom Kategori dan Diubah disembunyikan (ada di detail).
    final dense = selected != null && PosBreakpoints.isCompact(context);
    final active = products.where((p) => p.active);
    final low = active.where((p) => p.lowStock).length;
    final out = active.where((p) => p.soldOut).length;

    final phone = PosBreakpoints.isPhone(context);
    void openCategories() => showPosDialog<void>(
      context: context,
      builder: (_) => const CategoryDialog(),
    );
    void openEvents() => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const EventHargaPage()));
    final header = PageHeader(
      title: 'Produk',
      trailing: [
        SearchField(
          hint: 'Cari nama, kategori, SKU…',
          width: PosBreakpoints.isCompact(context) ? 240 : 400,
          onChanged: (v) => setState(() => _query = v),
        ),
        if (phone)
          _QuickLinks(
            children: [
              PermissionGate(
                permission: Permission.manageProducts,
                child: HeaderButton(
                  label: 'Kategori',
                  icon: LucideIcons.tags,
                  onPressed: openCategories,
                ),
              ),
              HeaderButton(
                label: 'Event Harga',
                icon: LucideIcons.badgePercent,
                onPressed: openEvents,
              ),
            ],
          )
        else ...[
          PermissionGate(
            permission: Permission.manageProducts,
            child: HeaderButton(
              label: 'Kategori',
              icon: LucideIcons.tags,
              onPressed: openCategories,
            ),
          ),
          HeaderButton(
            label: 'Event Harga',
            icon: LucideIcons.badgePercent,
            onPressed: openEvents,
          ),
          PermissionGate(
            permission: Permission.manageProducts,
            child: HeaderButton.primary(
              label: 'Tambah produk',
              shortLabel: 'Tambah',
              icon: LucideIcons.plus,
              onPressed: _add,
            ),
          ),
        ],
      ],
    );

    if (products.isEmpty) {
      return Column(
        children: [
          header,
          const Divider(),
          const Expanded(
            child: EmptyState(
              title: 'Belum ada produk',
              message: 'Ketuk Tambah produk biar bisa mulai jualan.',
            ),
          ),
        ],
      );
    }
    return ListDetailLayout(
      onCloseDetail: () => setState(() => _selectedId = null),
      header: header,
      list: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        child: Column(
          children: [
            StatRow(
              cards: [
                StatCard(label: 'Produk', value: '${products.length}'),
                StatCard(label: 'Menipis', value: '$low'),
                StatCard(label: 'Habis', value: '$out'),
              ],
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: CategoryFilterBar(
                categories: categories,
                products: products,
                selectedId: _categoryId,
                onSelected: (id) => setState(() {
                  _categoryId = id;
                  _subcategoryId = null;
                }),
              ),
            ),
            if (currentCategory != null && subs.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: SubcategoryFilterBar(
                  categoryName: currentCategory.name,
                  subcategories: subs,
                  products: products
                      .where((p) => p.categoryId == _categoryId)
                      .toList(),
                  selectedId: subCurrent?.id,
                  onSelected: (id) => setState(() => _subcategoryId = id),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: DataTableCard(
                columns: [
                  const PosColumn('Nama'),
                  if (!dense)
                    const PosColumn('Kategori', width: 220, optional: true),
                  const PosColumn('Harga', width: 92, alignEnd: true),
                  if (!dense)
                    const PosColumn(
                      'Modal',
                      width: 92,
                      alignEnd: true,
                      optional: true,
                    ),
                  const PosColumn('Stok', width: 60, alignEnd: true),
                  const PosColumn('Status', width: 84),
                  if (!dense)
                    const PosColumn('Diubah', width: 240, optional: true),
                ],
                rowCount: visible.length,
                empty: const EmptyState(
                  title: 'Produk tidak ditemukan',
                  message: 'Coba kata kunci lain.',
                ),
                rowBuilder: (i) {
                  final p = visible[i];
                  return PosRow(
                    selected: p.id == selected?.id,
                    // Tap baris yang sama lagi untuk menutup detail.
                    onTap: () => setState(
                      () => _selectedId = _selectedId == p.id ? null : p.id,
                    ),
                    cells: [
                      NameCell(
                        p.name,
                        caption: p.sku == null ? null : 'SKU ${p.sku}',
                      ),
                      if (!dense)
                        Text(
                          _categoryLabel(p, allSubs),
                          style: PosText.bodyMuted,
                        ),
                      NumText(formatRupiah(p.price), strong: true),
                      if (!dense)
                        switch (p.hpp) {
                          final h? => NumText(formatRupiah(h)),
                          null => const PosBadge(
                            'Belum',
                            tone: PosBadgeTone.warning,
                            solid: true,
                          ),
                        },
                      NumText(formatThousands(p.stock), strong: true),
                      StockBadge(product: p),
                      if (!dense)
                        NumText(
                          p.updatedAt == null
                              ? ''
                              : formatCompactDateTime(p.updatedAt!),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      detail: selected == null
          ? null
          : _ProductDetail(
              product: selected,
              onClose: () => setState(() => _selectedId = null),
            ),
    );
  }

  @override
  void initState() {
    super.initState();
    ref.listenManual(focusProductProvider, (_, id) {
      if (id == null) return;
      setState(() => _selectedId = id);
      ref.read(focusProductProvider.notifier).clear();
    }, fireImmediately: true);
  }

  Future<void> _add() async {
    final id = await showPosDialog<String>(
      context: context,
      builder: (_) => const ProductForm(),
    );
    if (id == null) return;
    setState(() => _selectedId = id);
    // Produk baru langsung lanjut ke HPP (tutup bila mau diisi nanti dari detail produk).
    final created =
        (await ref.read(catalogRepositoryProvider).watchProducts().first)
            .where((p) => p.id == id)
            .firstOrNull;
    if (created != null && mounted) await showHppForm(context, ref, created);
  }
}

/// HP: pintasan di bawah kolom cari, sebaris, menggantikan menu titik tiga.
class _QuickLinks extends StatelessWidget implements HeaderField {
  const _QuickLinks({required this.children});
  final List<Widget> children;

  @override
  bool get fillsWidth => true;

  @override
  Widget build(BuildContext context) =>
      Row(spacing: 8, children: [for (final c in children) Flexible(child: c)]);
}
