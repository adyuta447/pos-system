import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/providers.dart';

final _digits = FilteringTextInputFormatter.digitsOnly;

int _tariffOf(WidgetRef ref) =>
    ref.watch(settingsProvider).value?.plnTariffSen ?? defaultPlnTariffSen;

/// Ringkasan biaya per porsi untuk satu bahan, mis. "Rp110 / porsi".
String consumableCostLabel(ConsumableView c, int tariffSen) {
  if (c.kind == ConsumableKind.ingredient) {
    final pack = c.portionsPerUnit;
    if (pack == null || pack <= 0) return 'Data belum lengkap';
    return '${formatRupiah(c.lastPrice)} / ${formatThousands(pack)} ${c.unitLabel}';
  }
  final perPortion = c.costPerPortion(tariffSenPerKwh: tariffSen);
  if (perPortion == null) return 'Data belum lengkap';
  if (c.kind == ConsumableKind.appliance) {
    final perCook = applianceCostPerCook(
      watt: c.watt!,
      cookMinutes: c.cookMinutes!,
      warmWatt: c.warmWatt,
      warmMinutes: c.warmMinutes,
      tariffSenPerKwh: tariffSen,
    );
    final token = perCook > 0 ? ' · token Rp10.000 ≈ ${10000 ~/ perCook}× pakai' : '';
    return '${formatRupiah(perCook)} / pakai · ${formatRupiah(perPortion)} / porsi$token';
  }
  return '${formatRupiah(perPortion)} / porsi';
}

String _sectionTitle(ConsumableKind k) => switch (k) {
  ConsumableKind.ingredient => 'Bahan baku',
  ConsumableKind.yieldBased => 'Habis pakai (gas, minyak)',
  ConsumableKind.appliance => 'Listrik alat',
};

/// Daftar bahan baku, gas/minyak, dan listrik alat yang dipakai bersama di HPP produk.
class ConsumableDialog extends ConsumerWidget {
  const ConsumableDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(consumablesProvider).value ?? const <ConsumableView>[];
    final tariff = _tariffOf(ref);
    Future<void> open([ConsumableView? c, ConsumableKind? kind]) => showDialog<String>(
      context: context,
      builder: (_) => ConsumableForm(consumable: c, initialKind: kind),
    );

    return PosFormDialog(
      title: 'Bahan & alat',
      maxWidth: 560,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Diisi sekali, dipakai banyak produk. Ubah harga di sini, HPP semua produk yang '
            'memakainya ikut berubah. Harga juga ikut pembelian yang dicatat di Pengeluaran.',
            style: PosText.bodyMuted.copyWith(height: 1.5),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text('Belum ada bahan atau alat.', style: PosText.bodyMuted),
            ),
          for (final kind in ConsumableKind.values)
            if (items.where((c) => c.kind == kind).toList() case final group
                when group.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 2),
                child: Row(
                  children: [
                    Expanded(child: Text(_sectionTitle(kind), style: PosText.heading)),
                    IconButton(
                      tooltip: 'Tambah ${kind.label.toLowerCase()}',
                      icon: const Icon(LucideIcons.plus, size: 16),
                      onPressed: () => open(null, kind),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              for (final c in group)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name, style: PosText.bodyStrong),
                            Text(
                              [
                                if (c.kind == ConsumableKind.yieldBased)
                                  '${formatRupiah(c.lastPrice)}'
                                      '${c.unitLabel.isEmpty ? '' : ' / ${c.unitLabel}'}',
                                consumableCostLabel(c, tariff),
                              ].join(' · '),
                              style: PosText.caption,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ubah',
                        icon: const Icon(LucideIcons.pencil, size: 16),
                        onPressed: () => open(c),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(LucideIcons.trash2, size: 16, color: PosColors.red),
                        onPressed: () => _confirmDelete(context, ref, c),
                      ),
                    ],
                  ),
                ),
            ],
        ],
      ),
      actions: [
        PosButton.secondary(
          label: 'Tutup',
          size: PosButtonSize.md,
          onPressed: () => Navigator.pop(context),
        ),
        PosButton.primary(
          label: 'Tambah',
          icon: LucideIcons.plus,
          size: PosButtonSize.md,
          onPressed: () => open(),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, ConsumableView c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => PosFormDialog(
        title: 'Hapus ${c.name}?',
        body: Text(
          'Bahan ini dilepas dari semua produk dan HPP produk tersebut dihitung ulang.',
          style: PosText.bodyMuted.copyWith(height: 1.5),
        ),
        actions: [
          PosButton.secondary(
            label: 'Batal',
            size: PosButtonSize.md,
            onPressed: () => Navigator.pop(d, false),
          ),
          PosButton.danger(
            label: 'Hapus',
            size: PosButtonSize.md,
            onPressed: () => Navigator.pop(d, true),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(catalogRepositoryProvider).deleteConsumable(c.id);
  }
}

/// Tambah atau ubah satu bahan. Pemilik hanya mengisi yang bisa dilihat atau dihitung:
/// harga beli, perkiraan porsi per unit (dikoreksi data nyata), watt stiker, dan menit.
class ConsumableForm extends ConsumerStatefulWidget {
  const ConsumableForm({super.key, this.consumable, this.initialKind});
  final ConsumableView? consumable;
  final ConsumableKind? initialKind;

  @override
  ConsumerState<ConsumableForm> createState() => _ConsumableFormState();
}

class _ConsumableFormState extends ConsumerState<ConsumableForm> {
  final _form = GlobalKey<FormState>();
  late final _c = widget.consumable;
  late var _kind = _c?.kind ?? widget.initialKind ?? ConsumableKind.ingredient;

  /// Satuan takaran bahan baku.
  late var _base = _c?.kind == ConsumableKind.ingredient && _c!.unitLabel.isNotEmpty
      ? _c.unitLabel
      : _baseUnits.first;
  static const _baseUnits = ['g', 'ml', 'pcs'];

  /// Porsi nyata per unit dari pembelian di Pengeluaran (hanya saat mengubah gas/minyak).
  ({int portions, int units})? _measured;
  String? _nameError;
  var _saving = false;

  late final _name = TextEditingController(text: _c?.name);
  late final _unit = TextEditingController(text: _c?.unitLabel);
  late final _price = TextEditingController(
    text: _c != null && _c.kind.purchased ? formatThousands(_c.lastPrice) : '',
  );
  late final _ppu = TextEditingController(text: _c?.portionsPerUnit?.toString());
  late final _watt = TextEditingController(text: _c?.watt?.toString());
  late final _cook = TextEditingController(text: _c?.cookMinutes?.toString());
  late final _warmWatt = TextEditingController(
    text: (_c?.warmWatt ?? 0) > 0 ? _c!.warmWatt.toString() : '',
  );
  late final _warmMin = TextEditingController(
    text: (_c?.warmMinutes ?? 0) > 0 ? _c!.warmMinutes.toString() : '',
  );
  late final _ppc = TextEditingController(text: _c?.portionsPerCook?.toString());

  List<TextEditingController> get _all =>
      [_name, _unit, _price, _ppu, _watt, _cook, _warmWatt, _warmMin, _ppc];

  @override
  void initState() {
    super.initState();
    if (_c case final c? when c.kind == ConsumableKind.yieldBased) {
      ref.read(catalogRepositoryProvider).measuredPortionsPerUnit(c.id).then((m) {
        if (mounted) setState(() => _measured = m);
      });
    }
  }

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  int? _int(TextEditingController c) => parseFormattedInt(c.text);

  ConsumableView get _draft => ConsumableView(
    id: _c?.id ?? '',
    name: _name.text.trim(),
    kind: _kind,
    unitLabel: switch (_kind) {
      ConsumableKind.ingredient => _base,
      ConsumableKind.yieldBased => _unit.text.trim(),
      ConsumableKind.appliance => '',
    },
    lastPrice: _int(_price) ?? 0,
    portionsPerUnit: _int(_ppu),
    watt: _int(_watt),
    cookMinutes: _int(_cook),
    warmWatt: _int(_warmWatt) ?? 0,
    warmMinutes: _int(_warmMin) ?? 0,
    portionsPerCook: _int(_ppc),
  );

  Future<void> _save() async {
    setState(() => _nameError = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final id = await ref.read(catalogRepositoryProvider).saveConsumable(_draft);
      if (mounted) Navigator.pop(context, id);
    } on DuplicateNameException {
      setState(() => _nameError = 'Nama sudah dipakai');
      _form.currentState!.validate();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _positive(String? v) => (parseFormattedInt(v) ?? 0) <= 0 ? 'Wajib, lebih dari 0' : null;

  Widget _number(
    TextEditingController c,
    String label, {
    String? suffix,
    String? helper,
    bool required = true,
  }) => TextFormField(
    controller: c,
    keyboardType: TextInputType.number,
    inputFormatters: [_digits, LengthLimitingTextInputFormatter(6)],
    decoration: InputDecoration(labelText: label, suffixText: suffix, helperText: helper),
    validator: required ? _positive : null,
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) {
    final tariff = _tariffOf(ref);
    final yieldBased = _kind == ConsumableKind.yieldBased;
    final unit = _unit.text.trim().isEmpty ? 'unit' : _unit.text.trim();
    return PosFormDialog(
      title: _c == null ? 'Tambah bahan / alat' : 'Ubah ${_c.name}',
      body: Form(
        key: _form,
        child: Column(
          spacing: 16,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_c == null)
              PosSegmented(
                labels: [for (final k in ConsumableKind.values) k.label],
                selected: _kind.index,
                onChanged: (i) => setState(() => _kind = ConsumableKind.values[i]),
              ),
            TextFormField(
              controller: _name,
              autofocus: _c == null,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nama',
                hintText: switch (_kind) {
                  ConsumableKind.ingredient => 'Contoh: Beras, Ayam potong, Cabai rawit',
                  ConsumableKind.yieldBased => 'Contoh: Gas 3 kg, Minyak goreng',
                  ConsumableKind.appliance => 'Contoh: Rice cooker, Blender, Oven',
                },
              ),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Nama wajib diisi' : _nameError,
            ),
            if (_kind == ConsumableKind.ingredient) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsInputFormatter()],
                      decoration: const InputDecoration(
                        labelText: 'Harga beli per kemasan',
                        prefixText: 'Rp ',
                      ),
                      validator: (v) => parseFormattedInt(v) == null ? 'Wajib diisi' : null,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  Expanded(
                    child: _number(_ppu, 'Isi kemasan', suffix: _base, helper: 'Mis. 1 kg = 1000 g'),
                  ),
                ],
              ),
              PosSegmented(
                labels: _baseUnits,
                selected: _baseUnits.indexOf(_base),
                onChanged: (i) => setState(() => _base = _baseUnits[i]),
              ),
            ] else if (yieldBased) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsInputFormatter()],
                      decoration: InputDecoration(
                        labelText: 'Harga beli per $unit',
                        prefixText: 'Rp ',
                      ),
                      validator: (v) => parseFormattedInt(v) == null ? 'Wajib diisi' : null,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  Expanded(
                    child: TextFormField(
                      controller: _unit,
                      decoration: const InputDecoration(
                        labelText: 'Satuan',
                        hintText: 'tabung, jerigen',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              _number(
                _ppu,
                '1 $unit cukup untuk kira-kira berapa porsi?',
                suffix: 'porsi',
                helper: 'Semua menu digabung. Menu yang lebih boros: atur bobot di resep.',
              ),
              if (_measured case final m?)
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                  decoration: BoxDecoration(
                    color: PosColors.greenBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Data nyata: ${formatThousands(m.portions)} porsi per $unit '
                          '(dari ${m.units} $unit terakhir)',
                          style: PosText.body.copyWith(color: PosColors.green),
                        ),
                      ),
                      PosButton.ghost(
                        label: 'Pakai',
                        size: PosButtonSize.sm,
                        onPressed: () => setState(() => _ppu.text = '${m.portions}'),
                      ),
                    ],
                  ),
                )
              else if (_c != null)
                Text(
                  'Saran dari data nyata muncul setelah 2 kali pembelian $unit dicatat '
                  'di Pengeluaran (tautkan ke bahan ini).',
                  style: PosText.caption,
                ),
            ] else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Expanded(child: _number(_watt, 'Daya (lihat stiker)', suffix: 'W')),
                  Expanded(child: _number(_cook, 'Lama sekali pakai', suffix: 'menit')),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  Expanded(
                    child: _number(
                      _warmWatt,
                      'Daya mode hangat/siaga',
                      suffix: 'W',
                      helper: 'Opsional',
                      required: false,
                    ),
                  ),
                  Expanded(
                    child: _number(
                      _warmMin,
                      'Lama mode hangat/siaga',
                      suffix: 'menit',
                      helper: 'Opsional',
                      required: false,
                    ),
                  ),
                ],
              ),
              _number(_ppc, 'Porsi per sekali pakai', suffix: 'porsi'),
              Text(
                'Untuk alat yang dipakai per batch. Kulkas dan lampu yang menyala terus '
                'tidak perlu diisi: sudah termasuk biaya tetap lewat tagihan PLN. '
                'Tarif ${formatSen(tariff)}/kWh (ubah di Laporan BEP → Atur BEP).',
                style: PosText.caption.copyWith(height: 1.4),
              ),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: PosColors.subtle,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Biaya: ${consumableCostLabel(_draft, tariff)}',
                style: PosText.bodyStrong,
              ),
            ),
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
}
