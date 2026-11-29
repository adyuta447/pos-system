import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/providers.dart';
import 'consumable_dialog.dart';

/// Buka form HPP setelah susunan biaya tersimpan selesai dimuat.
Future<void> showHppForm(BuildContext context, WidgetRef ref, ProductView product) async {
  final cost = await ref.read(catalogRepositoryProvider).watchProductCost(product.id).first;
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (_) => HppForm(product: product, initial: cost),
  );
}

class _DirectRow {
  _DirectRow([DirectCost? d])
    : name = TextEditingController(text: d?.name),
      cost = TextEditingController(text: d == null ? '' : formatThousands(d.costPerPortion));
  final TextEditingController name;
  final TextEditingController cost;

  void dispose() {
    name.dispose();
    cost.dispose();
  }
}

/// HPP per porsi = komponen langsung + bahan habis pakai (variable costing).
/// Persentase hanya ditampilkan, tidak pernah diketik.
class HppForm extends ConsumerStatefulWidget {
  const HppForm({super.key, required this.product, required this.initial});
  final ProductView product;
  final ProductCost initial;

  @override
  ConsumerState<HppForm> createState() => _HppFormState();
}

class _HppFormState extends ConsumerState<HppForm> {
  final _form = GlobalKey<FormState>();
  late final _rows = [for (final d in widget.initial.direct) _DirectRow(d)];
  late final _weights = {
    for (final l in widget.initial.consumables) l.consumableId: l.weight,
  };
  /// Input takaran bahan baku (desimal, mis. "0,5"); dibuat saat baris bahan baku tampil.
  /// [_weights] tetap menyimpan nilai mentah (takaran × 1000 untuk bahan baku).
  final _amounts = <String, TextEditingController>{};
  var _saving = false;

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    for (final c in _amounts.values) {
      c.dispose();
    }
    super.dispose();
  }

  int _weightOf(ConsumableView c) => switch (_amounts[c.id]) {
    final a? => parseAmount(a.text) ?? 0,
    null => _weights[c.id] ?? 1,
  };

  ProductCost get _draft => ProductCost(
    productId: widget.product.id,
    direct: [
      for (final r in _rows)
        if (r.name.text.trim().isNotEmpty || r.cost.text.isNotEmpty)
          DirectCost(name: r.name.text.trim(), costPerPortion: parseFormattedInt(r.cost.text) ?? 0),
    ],
    consumables: [
      for (final MapEntry(:key, :value) in _weights.entries)
        // Takaran belum diisi (0) dilewati: preview tidak crash, validator menahan Simpan.
        if (switch (_amounts[key]) {
              final a? => parseAmount(a.text) ?? 0,
              null => value,
            }
            case final w when w >= 1)
          ConsumableLink(consumableId: key, weight: w),
    ],
  );

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(catalogRepositoryProvider).saveProductCost(_draft);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final consumables = ref.watch(consumablesProvider).value ?? const <ConsumableView>[];
    final tariff = ref.watch(settingsProvider).value?.plnTariffSen ?? defaultPlnTariffSen;
    final draft = _draft;
    final hpp = draft.hpp({for (final c in consumables) c.id: c}, tariffSenPerKwh: tariff);
    final price = widget.product.price;
    final ingredients = [for (final c in consumables) if (c.kind == ConsumableKind.ingredient) c];
    final shared = [for (final c in consumables) if (c.kind != ConsumableKind.ingredient) c];

    return PosFormDialog(
      title: 'HPP ${widget.product.name}',
      maxWidth: 600,
      body: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Resep: bahan baku per porsi', style: PosText.heading)),
                PosButton.ghost(
                  label: 'Kelola bahan',
                  size: PosButtonSize.sm,
                  onPressed: () =>
                      showDialog<void>(context: context, builder: (_) => const ConsumableDialog()),
                ),
              ],
            ),
            if (ingredients.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('Belum ada bahan baku. Tap Kelola bahan.', style: PosText.bodyMuted),
              ),
            for (final c in ingredients) _ingredientRow(c, tariff),
            const SizedBox(height: 16),
            Text('Gas, minyak & listrik alat', style: PosText.heading),
            Text(
              'Bobot 2 = produk ini memakai dua kali lipat (mis. digoreng lebih lama).',
              style: PosText.caption,
            ),
            const SizedBox(height: 4),
            if (shared.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('Belum ada gas, minyak, atau alat.', style: PosText.bodyMuted),
              ),
            for (final c in shared) _consumableRow(c, tariff),
            const SizedBox(height: 16),
            Text('Biaya lain per porsi (opsional)', style: PosText.heading),
            Text('Untuk biaya tanpa takaran, mis. bumbu racik Rp800.', style: PosText.caption),
            const SizedBox(height: 8),
            for (final (i, r) in _rows.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: r.name,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Komponen', isDense: true),
                        validator: (v) =>
                            (v ?? '').trim().isEmpty && r.cost.text.isNotEmpty ? 'Isi nama' : null,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: r.cost,
                        keyboardType: TextInputType.number,
                        inputFormatters: [ThousandsInputFormatter(maxDigits: 7)],
                        decoration: const InputDecoration(
                          labelText: 'Rp / porsi',
                          prefixText: 'Rp ',
                          isDense: true,
                        ),
                        validator: (v) => r.name.text.trim().isNotEmpty && parseFormattedInt(v) == null
                            ? 'Isi biaya'
                            : null,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus baris',
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: () => setState(() => _rows.removeAt(i).dispose()),
                    ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: PosButton.ghost(
                label: 'Tambah biaya lain',
                icon: LucideIcons.plus,
                size: PosButtonSize.sm,
                onPressed: () => setState(() => _rows.add(_DirectRow())),
              ),
            ),
            const Divider(height: 24),
            SummaryRow('HPP per porsi', hpp == null ? 'Belum diatur' : formatRupiah(hpp), strong: true),
            if (hpp != null) ...[
              const SizedBox(height: 6),
              SummaryRow('Harga jual', formatRupiah(price)),
              const SizedBox(height: 6),
              SummaryRow(
                'Margin kontribusi',
                '${formatRupiah(price - hpp)} (${formatBp(_ratioBp(price - hpp, price))})',
                valueColor: price - hpp <= 0 ? PosColors.red : PosColors.green,
              ),
              if (price - hpp <= 0) ...[
                const SizedBox(height: 6),
                Text(
                  'Harga jual tidak menutup HPP: produk ini tidak akan pernah balik modal.',
                  style: PosText.caption.copyWith(color: PosColors.red),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: () => Navigator.pop(context),
        ),
        PosButton.primary(
          label: 'Simpan',
          size: PosButtonSize.md,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }

  Widget _ingredientRow(ConsumableView c, int tariff) {
    final on = _weights.containsKey(c.id);
    final amount = _weightOf(c);
    final cost = amount < 1 ? null : c.costPerPortion(weight: amount, tariffSenPerKwh: tariff);
    return Row(
      spacing: 8,
      children: [
        Checkbox(
          value: on,
          onChanged: (v) => setState(() {
            if (v == true) {
              _weights[c.id] = 0; // takaran diisi kasir; 0 = belum diisi
              _amounts[c.id]?.clear();
            } else {
              _weights.remove(c.id);
            }
          }),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.name, style: PosText.body),
              Text(
                on && cost != null ? formatRupiah(cost) : consumableCostLabel(c, tariff),
                style: PosText.caption,
              ),
            ],
          ),
        ),
        if (on)
          SizedBox(
            width: 120,
            child: TextFormField(
              controller: _amounts.putIfAbsent(
                c.id,
                () => TextEditingController(
                  text: (_weights[c.id] ?? 0) > 0 ? formatAmount(_weights[c.id]!) : '',
                ),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))],
              decoration: InputDecoration(
                labelText: 'Takaran',
                suffixText: c.unitLabel,
                isDense: true,
              ),
              validator: (v) => (parseAmount(v) ?? 0) < 1 ? 'Isi takaran' : null,
              onChanged: (_) => setState(() {}),
            ),
          ),
      ],
    );
  }

  Widget _consumableRow(ConsumableView c, int tariff) {
    final weight = _weights[c.id];
    final cost = c.costPerPortion(weight: weight ?? 1, tariffSenPerKwh: tariff);
    return Row(
      children: [
        Checkbox(
          value: weight != null,
          onChanged: (v) => setState(() => v == true ? _weights[c.id] = 1 : _weights.remove(c.id)),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.name, style: PosText.body),
              Text(
                cost == null ? 'Data belum lengkap' : '${formatRupiah(cost)} / porsi',
                style: PosText.caption,
              ),
            ],
          ),
        ),
        if (weight != null)
          QtyStepper(
            qty: weight,
            onMinus: weight <= 1 ? null : () => setState(() => _weights[c.id] = weight - 1),
            onPlus: weight >= 9 ? null : () => setState(() => _weights[c.id] = weight + 1),
          ),
      ],
    );
  }
}

/// Rasio margin kontribusi per unit, dengan pembulatan yang sama seperti laporan BEP.
int _ratioBp(int margin, int price) =>
    calculateBep(fixedCost: 0, sales: price, variableCost: price - margin).contributionRatioBp ?? 0;
