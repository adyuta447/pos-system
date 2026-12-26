import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/price_cut_fields.dart';
import '../../app/providers.dart';

class EventHargaForm extends ConsumerStatefulWidget {
  const EventHargaForm({super.key, this.event});
  final PriceEventRule? event;

  @override
  ConsumerState<EventHargaForm> createState() => _EventHargaFormState();
}

class _EventHargaFormState extends ConsumerState<EventHargaForm> {
  final _form = GlobalKey<FormState>();
  late final _e = widget.event;
  late final _name = TextEditingController(text: _e?.name);
  final _value = TextEditingController();
  var _batch = BatchMode.newPrice;

  late var _start = _e?.startAt ?? ref.read(clockProvider)();
  // Selalu ada batas waktu supaya harga murah tidak jalan terus kalau lupa dikembalikan.
  late var _end = _e?.endAt ?? _defaultEnd(ref.read(clockProvider)());

  /// Menu terpilih -> kolom harga eventnya.
  late final _prices = <String, TextEditingController>{
    for (final MapEntry(:key, :value)
        in (_e?.prices ?? const <String, int>{}).entries)
      key: TextEditingController(text: formatThousands(value)),
  };

  String? _categoryId;
  String? _subcategoryId;
  String? _error;
  var _saving = false;
  var _edited = false;

  static DateTime _defaultEnd(DateTime start) {
    final tonight = DateTime(start.year, start.month, start.day, 22);
    return tonight.isAfter(start)
        ? tonight
        : DateTime(start.year, start.month, start.day + 1, 22);
  }

  @override
  void dispose() {
    _name.dispose();
    _value.dispose();
    for (final c in _prices.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _toggle(ProductView p, bool on) => setState(() {
    _edited = true;
    if (on) {
      _prices.putIfAbsent(
        p.id,
        () => TextEditingController(text: formatThousands(p.price)),
      );
    } else {
      _prices.remove(p.id)?.dispose();
    }
  });

  void _applyBatch(List<ProductView> products) {
    final value = parseFormattedInt(_value.text);
    if (value == null) return;
    setState(() {
      _edited = true;
      for (final p in products) {
        _prices[p.id]?.text = formatThousands(
          applyBatch(normalPrice: p.price, mode: _batch, value: value),
        );
      }
    });
  }

  Future<void> _pickDates() async {
    final now = ref.read(clockProvider)();
    final picked = await showPosRangePicker(
      context,
      title: 'Tanggal mulai dan selesai',
      initial: (from: _start, to: _end),
      lastDate: DateTime(now.year + 1, now.month, now.day),
      format: formatShortDate,
    );
    if (picked == null) return;
    DateTime on(DateTime day, DateTime time) =>
        DateTime(day.year, day.month, day.day, time.hour, time.minute);
    setState(() {
      _edited = true;
      _start = on(picked.from, _start);
      _end = on(picked.to, _end);
    });
  }

  Future<void> _pickTime({required bool start}) async {
    final current = start ? _start : _end;
    final t = await showPosTimePicker(
      context,
      title: start ? 'Jam mulai' : 'Jam selesai',
      initial: TimeOfDay.fromDateTime(current),
    );
    if (t == null) return;
    final next = DateTime(
      current.year,
      current.month,
      current.day,
      t.hour,
      t.minute,
    );
    setState(() {
      _edited = true;
      start ? _start = next : _end = next;
    });
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (_prices.isEmpty) {
      return setState(() => _error = 'Pilih minimal satu menu.');
    }
    if (!_end.isAfter(_start)) {
      return setState(
        () => _error = 'Waktu selesai harus sesudah waktu mulai.',
      );
    }
    // Menu yang sudah dihapus tidak tampil di daftar, jadi tidak ikut disimpan.
    final alive = {
      for (final p in ref.read(productsProvider).value ?? const <ProductView>[])
        p.id,
    };
    final prices = {
      for (final MapEntry(:key, :value) in _prices.entries)
        if (alive.contains(key)) key: parseFormattedInt(value.text)!,
    };
    if (prices.isEmpty) {
      return setState(() => _error = 'Pilih minimal satu menu.');
    }
    setState(() => _saving = true);
    try {
      final id = await ref
          .read(priceEventRepositoryProvider)
          .save(
            id: _e?.id,
            name: _name.text,
            startAt: _start,
            endAt: _end,
            prices: prices,
          );
      if (mounted) Navigator.pop(context, id);
    } on Object catch (e) {
      if (mounted) setState(() => _error = 'Event gagal disimpan. $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(productsProvider).value ?? const <ProductView>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <CategoryView>[];
    final allSubs =
        ref.watch(subcategoriesProvider).value ?? const <SubcategoryView>[];
    final pickable = [
      for (final p in all)
        if (p.active || _prices.containsKey(p.id)) p,
    ];
    final category = categories.where((c) => c.id == _categoryId).firstOrNull;
    final subs = activeSubcategoriesOf(category?.id, allSubs);
    final sub = subs.where((s) => s.id == _subcategoryId).firstOrNull;
    final visible = filterCatalog(
      pickable,
      categoryId: category?.id,
      subcategoryId: sub?.id,
    );
    final allOn =
        visible.isNotEmpty && visible.every((p) => _prices.containsKey(p.id));

    return PosFormDialog(
      title: _e == null ? 'Buat event harga' : 'Ubah event harga',
      maxWidth: 640,
      formKey: _form,
      dirty: _edited,
      busy: _saving,
      footer: _error == null
          ? null
          : AlertBanner(_error!, tone: AlertTone.danger),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        PosButton.primary(
          label: 'Simpan',
          size: PosButtonSize.md,
          onPressed: _saving ? null : _save,
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 20,
        children: [
          TextFormField(
            controller: _name,
            autofocus: _e == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nama event',
              hintText: 'Misalnya Lawan harga sebelah',
            ),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Nama wajib diisi' : null,
          ),
          DialogSection(
            title: 'Waktu',
            subtitle: 'Setelah selesai, harga otomatis kembali normal.',
            children: [
              const SizedBox(height: 8),
              PosPickerField(
                label: 'Tanggal',
                value: dateOnly(_start) == dateOnly(_end)
                    ? formatShortDate(_start)
                    : '${formatShortDate(_start)} – ${formatShortDate(_end)}',
                icon: LucideIcons.calendar,
                onTap: _pickDates,
              ),
              const SizedBox(height: 16),
              FieldRow(
                children: [
                  Expanded(
                    child: PosPickerField(
                      label: 'Jam mulai',
                      value: formatTime(_start),
                      icon: LucideIcons.clock,
                      onTap: () => _pickTime(start: true),
                    ),
                  ),
                  Expanded(
                    child: PosPickerField(
                      label: 'Jam selesai',
                      value: formatTime(_end),
                      icon: LucideIcons.clock,
                      onTap: () => _pickTime(start: false),
                    ),
                  ),
                ],
              ),
            ],
          ),
          DialogSection(
            title: 'Menu',
            subtitle: 'Centang menu yang ikut event.',
            children: [
              CategoryFilterBar(
                categories: categories,
                products: pickable,
                selectedId: category?.id,
                onSelected: (id) => setState(() {
                  _categoryId = id;
                  _subcategoryId = null;
                }),
              ),
              if (category != null && subs.isNotEmpty) ...[
                const SizedBox(height: 12),
                SubcategoryFilterBar(
                  categoryName: category.name,
                  subcategories: subs,
                  products: pickable
                      .where((p) => p.categoryId == category.id)
                      .toList(),
                  selectedId: sub?.id,
                  onSelected: (id) => setState(() => _subcategoryId = id),
                ),
              ],
              const SizedBox(height: 8),
              OptionRow(
                label: 'Pilih semua',
                caption: '${_prices.length} menu terpilih',
                checked: allOn,
                onChanged: (v) {
                  for (final p in visible) {
                    _toggle(p, v);
                  }
                },
              ),
            ],
          ),
          DialogSection(
            title: 'Ubah harga sekaligus',
            subtitle: 'Berlaku untuk semua menu yang dicentang.',
            children: [
              const SizedBox(height: 8),
              PriceCutFields(
                label: 'Cara ubah',
                modes: BatchMode.values,
                mode: _batch,
                controller: _value,
                onModeChanged: (m) => setState(() => _batch = m),
                onChanged: () => setState(() {}),
                trailing: PosButton.secondary(
                  label: 'Terapkan',
                  size: PosButtonSize.md,
                  onPressed:
                      _prices.isEmpty || parseFormattedInt(_value.text) == null
                      ? null
                      : () => _applyBatch(all),
                ),
              ),
            ],
          ),
          DialogSection(
            title: 'Harga per menu',
            // shortcut: semua baris dibangun sekaligus; pakai daftar lazy bila menu ratusan.
            children: [for (final p in visible) _row(p)],
          ),
        ],
      ),
    );
  }

  Widget _row(ProductView p) {
    final field = _prices[p.id];
    final price = parseFormattedInt(field?.text);
    final hpp = p.hpp;
    return OptionRow(
      key: ValueKey(p.id),
      label: p.name,
      checked: field != null,
      onChanged: (v) => _toggle(p, v),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formatRupiah(p.price),
            style: PosText.caption.copyWith(
              decoration: field == null ? null : TextDecoration.lineThrough,
            ),
          ),
          if (price != null && hpp != null && price < hpp)
            Text(
              'Di bawah modal ${formatRupiah(hpp)}',
              style: PosText.caption.copyWith(color: PosColors.red),
            ),
        ],
      ),
      trailing: field == null
          ? null
          : TextFormField(
              controller: field,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Harga event',
                prefixText: 'Rp ',
                isDense: true,
              ),
              validator: (v) =>
                  parseFormattedInt(v) == null ? 'Isi harga' : null,
              onChanged: (_) => setState(() {}),
            ),
    );
  }
}
