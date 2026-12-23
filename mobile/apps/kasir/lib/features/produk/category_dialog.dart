import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart' show CatalogRepository;
import 'package:pos_ui/pos_ui.dart';

import '../../app/providers.dart';

/// Kelola kategori sebagai pohon: tiap kategori bisa dibuka untuk melihat dan
/// menambah subkategorinya.
class CategoryDialog extends ConsumerStatefulWidget {
  const CategoryDialog({super.key});

  @override
  ConsumerState<CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<CategoryDialog> {
  final _open = <String>{};

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(categoriesProvider).value ?? const <CategoryView>[];
    final subcategories =
        ref.watch(subcategoriesProvider).value ?? const <SubcategoryView>[];
    final repo = ref.read(catalogRepositoryProvider);
    return PosFormDialog(
      title: 'Kategori',
      maxWidth: 440,
      body: Column(
        children: [
          if (categories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('Belum ada kategori.', style: PosText.bodyMuted),
            ),
          for (final c in categories)
            _CategoryNode(
              category: c,
              subcategories: [
                for (final s in subcategories)
                  if (s.categoryId == c.id) s,
              ],
              expanded: _open.contains(c.id),
              onToggle: () => setState(
                () =>
                    _open.contains(c.id) ? _open.remove(c.id) : _open.add(c.id),
              ),
              repo: repo,
            ),
        ],
      ),
      actions: [
        PosButton.secondary(
          label: 'Tutup',
          size: PosButtonSize.md,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        PosButton.primary(
          label: 'Tambah kategori',
          size: PosButtonSize.md,
          onPressed: () => showPosDialog<String>(
            context: context,
            builder: (_) => const CategoryNameDialog(),
          ),
        ),
      ],
    );
  }
}

class _CategoryNode extends StatelessWidget {
  final CategoryView category;
  final List<SubcategoryView> subcategories;
  final bool expanded;
  final VoidCallback onToggle;
  final CatalogRepository repo;
  const _CategoryNode({
    required this.category,
    required this.subcategories,
    required this.expanded,
    required this.onToggle,
    required this.repo,
  });

  @override
  Widget build(BuildContext context) {
    final c = category;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(PosRadius.sm),
                onTap: onToggle,
                child: Semantics(
                  button: true,
                  expanded: expanded,
                  label: c.name,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Icon(
                          expanded
                              ? LucideIcons.chevronDown
                              : LucideIcons.chevronRight,
                          size: 18,
                          color: PosColors.muted,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            c.name,
                            overflow: TextOverflow.ellipsis,
                            style: PosText.body.copyWith(
                              color: c.active ? PosColors.ink : PosColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (subcategories.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            '${subcategories.length}',
                            style: PosText.bodyMuted,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Ubah nama ${c.name}',
              icon: const Icon(LucideIcons.pencil, size: 20),
              onPressed: () => showPosDialog<String>(
                context: context,
                builder: (_) => CategoryNameDialog(category: c),
              ),
            ),
            Switch(
              value: c.active,
              onChanged: (v) =>
                  repo.saveCategory(id: c.id, name: c.name, active: v),
            ),
          ],
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.only(left: 9, bottom: 8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: PosColors.line)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final s in subcategories)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.name,
                              overflow: TextOverflow.ellipsis,
                              style: PosText.body.copyWith(
                                color: s.active
                                    ? PosColors.ink
                                    : PosColors.muted,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Ubah nama ${s.name}',
                            icon: const Icon(LucideIcons.pencil, size: 20),
                            onPressed: () => showPosDialog<String>(
                              context: context,
                              builder: (_) => SubcategoryNameDialog(
                                category: c,
                                subcategory: s,
                              ),
                            ),
                          ),
                          Switch(
                            value: s.active,
                            onChanged: (v) => repo.saveSubcategory(
                              id: s.id,
                              categoryId: c.id,
                              name: s.name,
                              active: v,
                            ),
                          ),
                        ],
                      ),
                    if (subcategories.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Belum ada subkategori.',
                          style: PosText.bodyMuted,
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: PosButton.secondary(
                        label: 'Tambah subkategori',
                        icon: LucideIcons.plus,
                        size: PosButtonSize.sm,
                        onPressed: () => showPosDialog<String>(
                          context: context,
                          builder: (_) => SubcategoryNameDialog(category: c),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Tambah ([category] null) atau ubah nama kategori. Pop dengan id kategori.
class CategoryNameDialog extends ConsumerStatefulWidget {
  final CategoryView? category;
  const CategoryNameDialog({super.key, this.category});

  @override
  ConsumerState<CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends ConsumerState<CategoryNameDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name);
  String? _error;

  @override
  Widget build(BuildContext context) {
    return PosFormDialog(
      title: widget.category == null ? 'Kategori baru' : 'Ubah kategori',
      maxWidth: 400,
      formKey: _form,
      body: TextFormField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Nama kategori'),
        validator: (v) =>
            (v ?? '').trim().isEmpty ? 'Nama wajib diisi' : _error,
        onFieldSubmitted: (_) => _save(),
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        PosButton.primary(
          label: 'Simpan',
          size: PosButtonSize.md,
          onPressed: _save,
        ),
      ],
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    final c = widget.category;
    try {
      final id = await ref
          .read(catalogRepositoryProvider)
          .saveCategory(id: c?.id, name: _name.text, active: c?.active ?? true);
      if (mounted) Navigator.pop(context, id);
    } on DuplicateNameException {
      setState(() => _error = 'Nama kategori sudah dipakai');
      _form.currentState!.validate();
    }
  }
}

/// Tambah ([subcategory] null) atau ubah nama subkategori di bawah [category].
/// Pop dengan id subkategori.
class SubcategoryNameDialog extends ConsumerStatefulWidget {
  final CategoryView category;
  final SubcategoryView? subcategory;
  const SubcategoryNameDialog({
    super.key,
    required this.category,
    this.subcategory,
  });

  @override
  ConsumerState<SubcategoryNameDialog> createState() =>
      _SubcategoryNameDialogState();
}

class _SubcategoryNameDialogState extends ConsumerState<SubcategoryNameDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.subcategory?.name);
  String? _error;

  @override
  Widget build(BuildContext context) {
    return PosFormDialog(
      title: widget.subcategory == null
          ? 'Subkategori baru'
          : 'Ubah subkategori',
      maxWidth: 400,
      formKey: _form,
      body: TextFormField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: 'Nama subkategori',
          helperText: 'Di bawah ${widget.category.name}',
        ),
        validator: (v) =>
            (v ?? '').trim().isEmpty ? 'Nama wajib diisi' : _error,
        onFieldSubmitted: (_) => _save(),
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        PosButton.primary(
          label: 'Simpan',
          size: PosButtonSize.md,
          onPressed: _save,
        ),
      ],
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    final s = widget.subcategory;
    try {
      final id = await ref
          .read(catalogRepositoryProvider)
          .saveSubcategory(
            id: s?.id,
            categoryId: widget.category.id,
            name: _name.text,
            active: s?.active ?? true,
          );
      if (mounted) Navigator.pop(context, id);
    } on DuplicateNameException {
      setState(() => _error = 'Nama subkategori sudah dipakai');
      _form.currentState!.validate();
    }
  }
}
