import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/providers.dart';
import 'consumable_form.dart';

Future<void> showHppForm(
  BuildContext context,
  WidgetRef ref,
  ProductView product,
) async {
  final cost = await ref
      .read(catalogRepositoryProvider)
      .watchProductCost(product.id)
      .first;
  if (!context.mounted) return;
  await showPosDialog<void>(
    context: context,
    builder: (_) => HppForm(product: product, initial: cost),
  );
}

/// Rasio margin kontribusi per unit, dengan pembulatan yang sama seperti laporan BEP.
/// HPP per porsi = komponen langsung + bahan habis pakai (variable costing).
/// Persentase hanya ditampilkan, tidak pernah diketik.
class HppForm extends ConsumerStatefulWidget {
  final ProductView product;
  final ProductCost initial;
  const HppForm({super.key, required this.product, required this.initial});

  @override
  ConsumerState<HppForm> createState() => _HppFormState();
}

class _DirectRow {
  final TextEditingController name;
  final TextEditingController cost;
  _DirectRow([DirectCost? d])
    : name = TextEditingController(text: d?.name),
      cost = TextEditingController(
        text: d == null ? '' : formatThousands(d.costPerPortion),
      );

  void dispose() {
    name.dispose();
    cost.dispose();
  }
}

class _HppFormState extends ConsumerState<HppForm> {
  final _form = GlobalKey<FormState>();
  late final _rows = [for (final d in widget.initial.direct) _DirectRow(d)];
  late final _weights = {
    for (final l in widget.initial.consumables) l.consumableId: l.weight,
  };

  final _amounts = <String, TextEditingController>{};
  var _saving = false;

  ProductCost get _draft => ProductCost(
    productId: widget.product.id,
    direct: [
      for (final r in _rows)
        if (r.name.text.trim().isNotEmpty || r.cost.text.isNotEmpty)
          DirectCost(
            name: r.name.text.trim(),
            costPerPortion: parseFormattedInt(r.cost.text) ?? 0,
          ),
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

  @override
  Widget build(BuildContext context) {
    final consumables =
        ref.watch(consumablesProvider).value ?? const <ConsumableView>[];
    final tariff =
        ref.watch(settingsProvider).value?.plnTariffSen ?? defaultPlnTariffSen;
    final draft = _draft;
    final hpp = draft.hpp({
      for (final c in consumables) c.id: c,
    }, tariffSenPerKwh: tariff);
    final price = widget.product.price;
    final ingredients = [
      for (final c in consumables)
        if (c.kind == ConsumableKind.ingredient) c,
    ];
    final shared = [
      for (final c in consumables)
        if (c.kind != ConsumableKind.ingredient) c,
    ];

    return PosFormDialog(
      title: 'Modal ${widget.product.name}',
      maxWidth: 600,
      formKey: _form,
      dirty: _draft != widget.initial,
      busy: _saving,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DialogSection(
            title: 'Bahan untuk 1 porsi',
            subtitle: 'Kalau harga bahan naik, modal semua menu yang memakainya ikut berubah.',
            trailing: PosButton.ghost(
              label: 'Kelola bahan',
              size: PosButtonSize.sm,
              onPressed: () async {
                final router = GoRouter.of(context);
                // Bertanya dulu bila HPP yang diisi belum disimpan.
                if (await Navigator.of(context).maybePop()) router.go('/bahan');
              },
            ),
            children: [
              if (ingredients.isEmpty)
                Text(
                  'Belum ada bahan baku. Ketuk Kelola bahan.',
                  style: PosText.bodyMuted,
                ),
              for (final c in ingredients) _ingredientRow(c, tariff),
            ],
          ),
          const SizedBox(height: 20),
          DialogSection(
            title: 'Gas & minyak',
            subtitle: 'Pilih angka 2 kalau menu ini lebih boros dua kali, misalnya digoreng lebih lama.',
            children: [
              if (shared.isEmpty)
                Text('Belum ada gas atau minyak.', style: PosText.bodyMuted),
              for (final c in shared) _consumableRow(c, tariff),
            ],
          ),
          const SizedBox(height: 20),
          DialogSection(
            title: 'Tambahan di luar bahan (opsional)',
            subtitle: 'Yang tidak perlu ditakar, langsung isi harganya. Misalnya bumbu racik Rp800.',
            children: [
              for (final (i, r) in _rows.indexed) _directRow(i, r),
              PosButton.ghost(
                label: 'Tambah',
                icon: LucideIcons.plus,
                size: PosButtonSize.sm,
                onPressed: () => setState(() => _rows.add(_DirectRow())),
              ),
            ],
          ),
        ],
      ),
      footer: Column(
        spacing: 12,
        children: [
          CostPreview(
            label: 'Modal per porsi',
            value: hpp == null ? 'Belum diatur' : formatRupiah(hpp),
            rows: [
              if (hpp != null) ('Harga jual', formatRupiah(price)),
              if (hpp != null)
                (
                  'Untung per porsi',
                  '${formatRupiah(price - hpp)} (${formatBp(ratioBp(price - hpp, price))})',
                ),
            ],
          ),
          if (hpp != null && price - hpp <= 0)
            const AlertBanner(
              'Harga jual masih di bawah modal, produk ini bakal rugi terus.',
              tone: AlertTone.danger,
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
          label: 'Simpan',
          size: PosButtonSize.md,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }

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

  Widget _consumableRow(ConsumableView c, int tariff) {
    final weight = _weights[c.id];
    final cost = c.costPerPortion(weight: weight ?? 1, tariffSenPerKwh: tariff);
    return OptionRow(
      label: c.name,
      caption: c.includedInRent
          ? 'Termasuk sewa'
          : cost == null
          ? 'Data belum lengkap'
          : '${formatRupiah(cost)} / porsi',
      checked: weight != null,
      onChanged: (v) =>
          setState(() => v ? _weights[c.id] = 1 : _weights.remove(c.id)),
      trailing: weight == null
          ? null
          : QtyStepper(
              qty: weight,
              onMinus: weight <= 1
                  ? null
                  : () => setState(() => _weights[c.id] = weight - 1),
              onPlus: weight >= 9
                  ? null
                  : () => setState(() => _weights[c.id] = weight + 1),
            ),
    );
  }

  Widget _directRow(int i, _DirectRow r) {
    return Padding(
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
              decoration: const InputDecoration(
                labelText: 'Nama',
                isDense: true,
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty && r.cost.text.isNotEmpty
                  ? 'Isi nama'
                  : null,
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
              validator: (v) =>
                  r.name.text.trim().isNotEmpty && parseFormattedInt(v) == null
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
    );
  }

  Widget _ingredientRow(ConsumableView c, int tariff) {
    final on = _weights.containsKey(c.id);
    final amount = _weightOf(c);
    final cost = amount < 1
        ? null
        : c.costPerPortion(weight: amount, tariffSenPerKwh: tariff);
    return OptionRow(
      label: c.name,
      caption: on && cost != null
          ? formatRupiah(cost)
          : consumableCostLabel(c, tariff),
      checked: on,
      onChanged: (v) => setState(() {
        if (v) {
          _weights[c.id] = 0; // takaran diisi kasir; 0 = belum diisi
          _amounts[c.id]?.clear();
        } else {
          _weights.remove(c.id);
        }
      }),
      trailing: TextFormField(
        controller: _amounts.putIfAbsent(
          c.id,
          () => TextEditingController(
            text: (_weights[c.id] ?? 0) > 0
                ? formatAmount(_weights[c.id]!)
                : '',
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
    );
  }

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

  int _weightOf(ConsumableView c) => switch (_amounts[c.id]) {
    final a? => parseAmount(a.text) ?? 0,
    null => _weights[c.id] ?? 1,
  };
}
