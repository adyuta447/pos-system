import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/period_filter.dart';
import '../../app/providers.dart';

class PengeluaranPage extends ConsumerStatefulWidget {
  const PengeluaranPage({super.key});

  @override
  ConsumerState<PengeluaranPage> createState() => _PengeluaranPageState();
}

class _ExpenseFormDialog extends ConsumerStatefulWidget {
  final DateTime day;
  final ExpenseView? existing;
  const _ExpenseFormDialog({required this.day, this.existing});

  @override
  ConsumerState<_ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends ConsumerState<_ExpenseFormDialog> {
  static final _plnWord = RegExp('listrik|pln|token', caseSensitive: false);
  final _form = GlobalKey<FormState>();
  late String _category;
  late final TextEditingController _item;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late ExpensePaymentSource _source;
  late CostType _costType;

  String? _consumableId;

  /// Nominal terakhir yang diisi otomatis dari harga bahan; diketik manual = berhenti ikut.
  int? _autoAmount;
  late final TextEditingController _qty;
  late bool _isPln;
  List<String> _recentItems = const [];

  var _saving = false;

  /// Pilihan di luar kolom isian (jenis biaya, sumber kas) ikut dihitung sebagai perubahan.
  var _edited = false;

  /// Tanda tagihan PLN hanya relevan untuk biaya tetap yang item-nya listrik.
  bool get _plnRelevant =>
      _costType == CostType.fixed && (_isPln || _plnWord.hasMatch(_item.text));

  List<ConsumableView> get _purchasable => [
    for (final c
        in ref.watch(consumablesProvider).value ?? const <ConsumableView>[])
      if (c.kind.purchased) c,
  ];

  /// Bahan tertaut sudah termasuk sewa: pembeliannya biaya tetap, tautannya tetap tampil.
  bool get _inRent =>
      _purchasable.any((c) => c.id == _consumableId && c.includedInRent);

  /// Tautan bahan menentukan jenis biayanya.
  void _link(ConsumableView? c) {
    _consumableId = c?.id;
    if (c != null) {
      _costType = c.includedInRent ? CostType.fixed : CostType.variable;
    }
    _prefillAmount();
  }

  @override
  Widget build(BuildContext context) {
    final categories = [
      ...expenseCategoryPresets,
      if (!expenseCategoryPresets.contains(_category)) _category,
    ];
    final (itemLabel, itemHint) = _itemMeta(_category);
    final suggestions = _buildSuggestions();
    return PosFormDialog(
      title: widget.existing == null ? 'Tambah biaya' : 'Ubah biaya',
      maxWidth: 640,
      formKey: _form,
      dirty: _edited,
      busy: _saving,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Kategori'),
            dropdownColor: PosColors.surface,
            items: [
              for (final preset in categories)
                DropdownMenuItem(value: preset, child: Text(preset)),
            ],
            onChanged: (v) {
              if (v == null || v == _category) return;
              setState(() {
                _category = v;
                _costType = defaultCostType(v);
                _recentItems = const [];
              });
              _loadRecentItems(v);
            },
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Kategori wajib diisi' : null,
          ),
          const SizedBox(height: 16),
          PosSegmentedField(
            label: 'Jenis biaya',
            labels: [for (final t in CostType.values) t.label],
            selected: _costType.index,
            onChanged: (i) => setState(() {
              _costType = CostType.values[i];
              _edited = true;
            }),
          ),
          const SizedBox(height: 6),
          Text(
            _costType == CostType.variable
                ? 'Dihitung per porsi lewat HPP, jadi di laporan laba tidak dobel.'
                : 'Biaya rutin bulanan seperti sewa, gaji tetap, internet, air, dan listrik.',
            style: PosText.caption,
          ),
          const SizedBox(height: 16),
          ..._linkFields(),
          TextFormField(
            controller: _item,
            autofocus: widget.existing == null,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: itemLabel,
              hintText: itemHint,
            ),
            onChanged: (_) => setState(() {}),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? '$itemLabel wajib diisi' : null,
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: suggestions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final suggestion = suggestions[i];
                  return PosChoiceChip(
                    label: suggestion,
                    selected:
                        _item.text.trim().toLowerCase() ==
                        suggestion.toLowerCase(),
                    onTap: () => setState(() {
                      _item.text = suggestion;
                      // Pilih bahan terdaftar = sekalian tautkan supaya harganya ikut terbarui.
                      final c = _purchasable
                          .where(
                            (c) =>
                                c.name.toLowerCase() ==
                                suggestion.toLowerCase(),
                          )
                          .firstOrNull;
                      if (c != null && _costType == CostType.variable) {
                        _link(c);
                      }
                    }),
                  );
                },
              ),
            ),
          ],
          if (_plnRelevant) ...[
            const SizedBox(height: 8),
            OptionRow(
              label: 'Ini tagihan listrik PLN bulanan',
              caption: 'Biar listrik alat yang sudah masuk HPP tidak dihitung dobel.',
              checked: _isPln,
              onChanged: (v) => setState(() => _isPln = v),
            ),
          ],
          const SizedBox(height: 16),
          TextFormField(
            controller: _amount,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Nominal (Rp)',
              prefixText: 'Rp ',
            ),
            validator: (v) {
              final n = parseFormattedInt(v) ?? 0;
              return n <= 0 ? 'Nominal harus lebih dari 0' : null;
            },
          ),
          const SizedBox(height: 16),
          PosSegmentedField(
            label: 'Sumber kas',
            labels: [for (final s in ExpensePaymentSource.values) s.label],
            selected: ExpensePaymentSource.values.indexOf(_source),
            onChanged: (i) => setState(() {
              _source = ExpensePaymentSource.values[i];
              _edited = true;
            }),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _note,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              hintText: 'Misalnya Beli es batu 2 bal',
            ),
          ),
        ],
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        PosButton.primary(
          label: _saving ? 'Menyimpan...' : 'Simpan',
          size: PosButtonSize.md,
          onPressed: _saving ? null : _submit,
        ),
      ],
    );
  }

  @override
  void dispose() {
    _item.dispose();
    _amount.dispose();
    _note.dispose();
    _qty.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _category = e?.category ?? expenseCategoryPresets.first;
    _item = TextEditingController(text: e?.item ?? '');
    _note = TextEditingController(text: e?.note ?? '');
    _amount = TextEditingController(
      text: e != null ? formatThousands(e.amount) : '',
    );
    _source = e?.source ?? ExpensePaymentSource.cash;
    _costType = e?.costType ?? defaultCostType(_category);
    _consumableId = e?.consumableId;
    _qty = TextEditingController(text: '${e?.qty ?? 1}');
    _isPln = e?.isPlnBill ?? false;
    _loadRecentItems(_category);
  }

  List<String> _buildSuggestions() {
    final seen = <String>{};
    final result = <String>[];
    void addAll(Iterable<String> source) {
      for (final s in source) {
        final trimmed = s.trim();
        if (trimmed.isEmpty) continue;
        if (seen.add(trimmed.toLowerCase())) result.add(trimmed);
      }
    }

    if (_costType == CostType.variable) addAll(_purchasable.map((c) => c.name));
    addAll(_recentItems);

    final query = _item.text.trim().toLowerCase();
    if (query.isEmpty) return result;
    return [
      for (final s in result)
        if (s.toLowerCase().contains(query)) s,
    ];
  }

  List<Widget> _linkFields() {
    if (_costType == CostType.fixed && !_inRent) return const [];
    final options = [
      for (final c
          in ref.watch(consumablesProvider).value ?? const <ConsumableView>[])
        if (c.kind.purchased) c,
    ];
    if (options.isEmpty) return const [];
    final selected = options.where((c) => c.id == _consumableId).firstOrNull;
    final unit =
        selected?.kind == ConsumableKind.ingredient ||
            (selected?.unitLabel ?? '').isEmpty
        ? 'kemasan'
        : selected!.unitLabel;
    return [
      FieldRow(
        children: [
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<String?>(
              key: ValueKey(selected?.id),
              initialValue: selected?.id,
              decoration: const InputDecoration(
                labelText: 'Pembelian bahan (opsional)',
                helperText: 'Harga terakhir bahan ikut diperbarui',
              ),
              dropdownColor: PosColors.surface,
              items: [
                const DropdownMenuItem<String?>(child: Text('Tidak ditautkan')),
                for (final c in options)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (id) => setState(() {
                final c = options.where((c) => c.id == id).firstOrNull;
                if (c != null && _item.text.trim().isEmpty) _item.text = c.name;
                _link(c);
              }),
            ),
          ),
          if (selected != null)
            Expanded(
              child: TextFormField(
                controller: _qty,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: InputDecoration(
                  labelText: 'Jumlah',
                  suffixText: unit,
                ),
                validator: (v) =>
                    (int.tryParse(v ?? '') ?? 0) < 1 ? 'Minimal 1' : null,
                onChanged: (_) => setState(_prefillAmount),
              ),
            ),
        ],
      ),
      if (selected?.includedInRent ?? false) ...[
        const SizedBox(height: 12),
        AlertBanner(
          '${selected!.name} sudah termasuk sewa. Catat hanya bila beli di luar '
          'jatah; dihitung sebagai biaya tetap tambahan.',
          tone: AlertTone.warning,
        ),
      ],
      const SizedBox(height: 16),
    ];
  }

  Future<void> _loadRecentItems(String category) async {
    final items = await ref
        .read(expenseRepositoryProvider)
        .recentItemsByCategory(category);
    if (!mounted || _category != category) return;
    setState(() => _recentItems = items);
  }

  /// Isi nominal = harga terakhir bahan × jumlah, selama nominal kosong atau masih hasil isi otomatis.
  void _prefillAmount() {
    final c = _purchasable.where((c) => c.id == _consumableId).firstOrNull;
    final current = parseFormattedInt(_amount.text);
    if (c == null ||
        c.lastPrice <= 0 ||
        (current != null && current != _autoAmount)) {
      return;
    }
    _autoAmount = c.lastPrice * (int.tryParse(_qty.text) ?? 1);
    _amount.text = formatThousands(_autoAmount!);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(expenseRepositoryProvider)
          .save(
            id: widget.existing?.id,
            category: _category,
            amount: parseFormattedInt(_amount.text) ?? 0,
            source: _source,
            date: widget.day,
            item: _item.text.trim(),
            note: _note.text.trim(),
            costType: _costType,
            // Field yang tersembunyi untuk jenis biaya terpilih tidak ikut tersimpan.
            consumableId: _costType == CostType.variable || _inRent
                ? _consumableId
                : null,
            qty: int.tryParse(_qty.text) ?? 1,
            isPlnBill: _plnRelevant && _isPln,
          );
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static (String label, String hint) _itemMeta(String category) =>
      switch (category) {
        'Bahan baku' => (
          'Nama bahan baku',
          'Misalnya Susu UHT, Gula aren, Biji kopi',
        ),
        'Logistik' => ('Keperluan logistik', 'Misalnya Ongkir, Bensin, Kurir'),
        'Operasional' => (
          'Keperluan operasional',
          'Misalnya Listrik, Air, Internet',
        ),
        'Kemasan' => ('Jenis kemasan', 'Misalnya Cup 16oz, Sedotan, Plastik'),
        _ => ('Keterangan item', 'Misalnya Peralatan, Biaya lain'),
      };
}

class _PengeluaranPageState extends ConsumerState<PengeluaranPage> {
  var _period = presetPeriod(0);
  CostType? _costType;
  ExpensePaymentSource? _source;

  @override
  Widget build(BuildContext context) => PhoneFab(
    fab: PosFab(label: 'Tambah biaya', onPressed: () => _openForm()),
    child: _content(context),
  );

  Widget _content(BuildContext context) {
    final list = ref.watch(expensesByRangeProvider(_period));
    final expenses = list.value ?? const <ExpenseView>[];

    final header = PageHeader(
      title: 'Biaya',
      subtitle: periodLabel(_period),
      trailing: [
        HeaderButton.pickDate(onPressed: _pickDay),
        if (!PosBreakpoints.isPhone(context))
          HeaderButton.primary(
            label: 'Tambah biaya',
            shortLabel: 'Tambah',
            icon: LucideIcons.plus,
            onPressed: () => _openForm(),
          ),
      ],
    );

    if (expenses.isEmpty) {
      return Column(
        children: [
          header,
          const Divider(),
          Expanded(
            child: list.isLoading
                ? const Center(child: CircularProgressIndicator())
                : const EmptyState(
                    illustration: PosIllustration.historyEmpty,
                    title: 'Belum ada biaya',
                    message: 'Catat belanja bahan, ongkir, atau biaya harian lain di sini.',
                  ),
          ),
        ],
      );
    }

    final visible = filterExpenses(
      expenses,
      costType: _costType,
      source: _source,
    );
    int sum(Iterable<ExpenseView> items) =>
        items.fold(0, (s, e) => s + e.amount);
    final total = sum(visible);
    final totalCash = sum(
      visible.where((e) => e.source == ExpensePaymentSource.cash),
    );
    final totalNonCash = sum(
      visible.where((e) => e.source == ExpensePaymentSource.nonCash),
    );

    return Column(
      children: [
        header,
        const Divider(),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            child: Column(
              children: [
                StatRow(
                  cards: [
                    StatCard(label: 'Total biaya', value: formatRupiah(total)),
                    StatCard(
                      label: 'Tunai (Laci)',
                      value: formatRupiah(totalCash),
                    ),
                    StatCard(
                      label: 'Non-tunai',
                      value: formatRupiah(totalNonCash),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _filters(expenses),
                const SizedBox(height: 16),
                Expanded(
                  child: visible.isEmpty
                      ? const EmptyState(
                          illustration: PosIllustration.historyEmpty,
                          title: 'Tidak ada biaya yang cocok',
                          message: 'Ubah filter jenis biaya atau sumber kas.',
                        )
                      : DataTableCard(
                          columns: const [
                            PosColumn('Waktu', width: 64),
                            PosColumn('Biaya'),
                            PosColumn('Catatan', width: 180, optional: true),
                            PosColumn('Sumber kas', width: 128),
                            PosColumn('Nominal', width: 110, alignEnd: true),
                            PosColumn('Aksi', width: 104, alignEnd: true),
                          ],
                          rowCount: visible.length,
                          rowBuilder: (i) {
                            final e = visible[i];
                            return PosRow(
                              onTap: () => _openForm(e),
                              cells: [
                                NumText(formatTime(e.createdAt)),
                                NameCell(
                                  (e.item ?? '').isEmpty ? e.category : e.item!,
                                  caption:
                                      '${(e.item ?? '').isEmpty ? '' : '${e.category}, '}'
                                      '${e.isPlnBill ? 'Tagihan PLN' : e.costType.label}',
                                ),
                                Text(
                                  e.note ?? '—',
                                  style: PosText.bodyMuted,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                PosBadge(
                                  e.source.label,
                                  icon: e.source == ExpensePaymentSource.cash
                                      ? LucideIcons.banknote
                                      : LucideIcons.landmark,
                                ),
                                NumText(formatRupiah(e.amount), strong: true),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      tooltip: 'Ubah',
                                      icon: const Icon(
                                        LucideIcons.pencil,
                                        size: 16,
                                      ),
                                      onPressed: () => _openForm(e),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus',
                                      icon: Icon(
                                        LucideIcons.trash2,
                                        size: 16,
                                        color: PosColors.red,
                                      ),
                                      onPressed: () => _confirmDelete(e),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Dua kelompok chip berjudul (jenis biaya, sumber kas), berdampingan bila muat. Hitungan tiap
  /// chip mengikuti filter di kelompok lainnya.
  Widget _filters(List<ExpenseView> expenses) {
    Widget group<T>({
      required String title,
      required List<T?> values,
      required String Function(T?) label,
      required T? current,
      required int Function(T?) count,
      required ValueChanged<T?> onPick,
    }) {
      final chips = [
        for (final v in values)
          CategoryChip(
            label: label(v),
            count: count(v),
            selected: v == current,
            onTap: () => onPick(v),
          ),
      ];
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(title, style: PosText.caption),
          // HP: satu baris yang digeser, tidak membungkus.
          PosBreakpoints.isPhone(context)
              ? SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(spacing: 8, children: chips),
                )
              : Wrap(spacing: 8, runSpacing: 8, children: chips),
        ],
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 32,
        runSpacing: 12,
        children: [
          group<CostType>(
            title: 'Filter jenis',
            values: const [null, CostType.fixed, CostType.variable],
            label: (t) => t?.label ?? 'Semua',
            current: _costType,
            count: (t) =>
                filterExpenses(expenses, costType: t, source: _source).length,
            onPick: (t) => setState(() => _costType = t),
          ),
          group<ExpensePaymentSource>(
            title: 'Filter sumber kas',
            values: const [
              null,
              ExpensePaymentSource.cash,
              ExpensePaymentSource.nonCash,
            ],
            label: (s) => s?.label ?? 'Semua',
            current: _source,
            count: (s) =>
                filterExpenses(expenses, costType: _costType, source: s).length,
            onPick: (s) => setState(() => _source = s),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(ExpenseView expense) async {
    final confirmed = await showConfirm(
      context,
      title: 'Hapus biaya?',
      message:
          'Catatan "${expense.category}" sebesar ${formatRupiah(expense.amount)} '
          'bakal hilang dari laporan tanggal ini.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!confirmed) return;
    await ref.read(expenseRepositoryProvider).delete(expense.id);
    if (mounted) {
      await showNotice(
        context,
        title: 'Biaya dihapus',
        message:
            '${expense.category} ${formatRupiah(expense.amount)} sudah dihapus dari laporan.',
      );
    }
  }

  Future<void> _openForm([ExpenseView? existing]) async {
    final saved = await showPosDialog<bool>(
      context: context,
      builder: (_) => _ExpenseFormDialog(day: _period.to, existing: existing),
    );
    if (saved == true && mounted) {
      await showNotice(
        context,
        title: existing == null ? 'Biaya dicatat' : 'Biaya diperbarui',
        message: 'Perubahan sudah masuk ke laporan.',
      );
    }
  }

  Future<void> _pickDay() async {
    final picked = await pickPeriod(context, _period);
    if (picked == null) return;
    setState(() {
      _period = picked;
      _costType = null;
      _source = null;
    });
  }
}
