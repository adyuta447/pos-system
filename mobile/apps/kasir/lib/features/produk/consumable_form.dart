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
String consumableCostLabel(
  ConsumableView c,
  int tariffSen, {
  bool withToken = true,
}) {
  if (c.includedInRent) return 'Termasuk sewa';
  if (c.kind == ConsumableKind.ingredient) {
    final pack = c.portionsPerUnit;
    if (pack == null || pack <= 0) return 'Data belum lengkap';
    return '${formatRupiah(c.lastPrice)} / ${formatThousands(pack)} ${c.unitLabel}';
  }
  final perPortion = c.costPerPortion(tariffSenPerKwh: tariffSen);
  if (perPortion == null) return 'Data belum lengkap';
  final perCook = c.costPerCook(tariffSenPerKwh: tariffSen);
  if (perCook != null) {
    final token = withToken && perCook > 0
        ? ', token Rp10.000 ≈ ${10000 ~/ perCook}× pakai'
        : '';
    return '${formatRupiah(perCook)} / pakai, ${formatRupiah(perPortion)} / porsi$token';
  }
  return '${formatRupiah(perPortion)} / porsi';
}

/// Pratinjau biaya satu bahan: satu angka utama, rincian di bawahnya. Dipakai form dan detail.
Widget consumableCostPreview(ConsumableView c, int tariffSen) {
  if (c.kind == ConsumableKind.ingredient) {
    return CostPreview(
      label: 'Harga beli',
      value: consumableCostLabel(c, tariffSen),
    );
  }
  if (c.includedInRent) {
    return const CostPreview(label: 'Biaya per porsi', value: 'Termasuk sewa');
  }
  final perPortion = c.costPerPortion(tariffSenPerKwh: tariffSen);
  if (perPortion == null) {
    return const CostPreview(
      label: 'Biaya per porsi',
      value: 'Data belum lengkap',
    );
  }
  final perCook = c.costPerCook(tariffSenPerKwh: tariffSen);
  return CostPreview(
    label: 'Biaya per porsi',
    value: formatRupiah(perPortion),
    rows: [
      if (perCook != null) ('Per sekali pakai', formatRupiah(perCook)),
      if (perCook != null && perCook > 0)
        ('Token Rp10.000 cukup untuk', '${10000 ~/ perCook}× pakai'),
    ],
  );
}

/// Dialog tambah atau ubah satu bahan. Pemilik hanya mengisi yang bisa dilihat atau dihitung:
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
  late var _base =
      _c?.kind == ConsumableKind.ingredient && _c!.unitLabel.isNotEmpty
      ? _c.unitLabel
      : _baseUnits.first;
  static const _baseUnits = ['g', 'ml', 'pcs'];

  late var _inRent = _c?.includedInRent ?? false;
  late final _quota = TextEditingController(text: _c?.monthlyQuota?.toString());

  /// Porsi nyata per unit dari pembelian di Pengeluaran (hanya saat mengubah gas/minyak).
  ({int portions, int units})? _measured;
  String? _nameError;
  var _saving = false;

  /// Pilihan jenis dan satuan (di luar kolom isian) ikut dihitung sebagai perubahan.
  var _edited = false;

  late final _name = TextEditingController(text: _c?.name);
  late final _unit = TextEditingController(text: _c?.unitLabel);
  late final _price = TextEditingController(
    text: _c != null && _c.kind.purchased ? formatThousands(_c.lastPrice) : '',
  );
  late final _ppu = TextEditingController(
    text: _c?.portionsPerUnit?.toString(),
  );
  late final _watt = TextEditingController(text: _c?.watt?.toString());
  late final _cook = TextEditingController(text: _c?.cookMinutes?.toString());
  late final _warmWatt = TextEditingController(
    text: (_c?.warmWatt ?? 0) > 0 ? _c!.warmWatt.toString() : '',
  );
  late final _warmMin = TextEditingController(
    text: (_c?.warmMinutes ?? 0) > 0 ? _c!.warmMinutes.toString() : '',
  );
  late final _ppc = TextEditingController(
    text: _c?.portionsPerCook?.toString(),
  );

  List<TextEditingController> get _all => [
    _name,
    _unit,
    _price,
    _ppu,
    _watt,
    _cook,
    _warmWatt,
    _warmMin,
    _ppc,
    _quota,
  ];

  @override
  void initState() {
    super.initState();
    if (_c case final c? when c.kind == ConsumableKind.yieldBased) {
      ref.read(catalogRepositoryProvider).measuredPortionsPerUnit(c.id).then((
        m,
      ) {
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
    includedInRent: _inRent && _kind != ConsumableKind.ingredient,
    monthlyQuota: _inRent ? _int(_quota) : null,
  );

  Future<void> _save() async {
    setState(() => _nameError = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final id = await ref
          .read(catalogRepositoryProvider)
          .saveConsumable(_draft);
      if (mounted) Navigator.pop(context, id);
    } on DuplicateNameException {
      setState(() => _nameError = 'Nama sudah dipakai');
      _form.currentState!.validate();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _positive(String? v) =>
      (parseFormattedInt(v) ?? 0) <= 0 ? 'Harus lebih dari 0' : null;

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
    decoration: InputDecoration(
      labelText: label,
      suffixText: suffix,
      helperText: helper,
    ),
    validator: required ? _positive : null,
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) {
    final tariff = _tariffOf(ref);
    final yieldBased = _kind == ConsumableKind.yieldBased;
    final unit = _unit.text.trim().isEmpty ? 'unit' : _unit.text.trim();
    return PosFormDialog(
      title: _c == null ? 'Tambah bahan atau alat' : 'Ubah ${_c.name}',
      formKey: _form,
      dirty: _edited,
      busy: _saving,
      footer: consumableCostPreview(_draft, tariff),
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
        spacing: 16,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_c == null)
            PosSegmented(
              labels: [for (final k in ConsumableKind.values) k.label],
              selected: _kind.index,
              onChanged: (i) => setState(() {
                _kind = ConsumableKind.values[i];
                _edited = true;
              }),
            ),
          TextFormField(
            controller: _name,
            autofocus: _c == null,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Nama',
              hintText: switch (_kind) {
                ConsumableKind.ingredient =>
                  'Misalnya Beras, Ayam potong, Cabai rawit',
                ConsumableKind.yieldBased => 'Misalnya Gas 3 kg, Minyak goreng',
                ConsumableKind.appliance =>
                  'Misalnya Rice cooker, Blender, Oven',
              },
            ),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Nama wajib diisi' : _nameError,
          ),
          if (_kind == ConsumableKind.ingredient) ...[
            FieldRow(
              minColumnWidth: 200,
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
                    validator: (v) =>
                        parseFormattedInt(v) == null ? 'Wajib diisi' : null,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                Expanded(
                  child: _number(
                    _ppu,
                    'Isi kemasan',
                    suffix: _base,
                    helper: 'Misalnya 1 kg isinya 1000 g',
                  ),
                ),
              ],
            ),
            PosSegmented(
              labels: _baseUnits,
              selected: _baseUnits.indexOf(_base),
              onChanged: (i) => setState(() {
                _base = _baseUnits[i];
                _edited = true;
              }),
            ),
          ] else if (yieldBased) ...[
            FieldRow(
              minColumnWidth: 200,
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
                    validator: (v) =>
                        parseFormattedInt(v) == null ? 'Wajib diisi' : null,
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
              helper: 'Hitung semua menu sekaligus. Menu yang lebih boros atur bobotnya di resep.',
            ),
            if (_measured case final m?)
              AlertBanner(
                'Data aslinya ${formatThousands(m.portions)} porsi per $unit '
                '(dari ${m.units} $unit terakhir)',
                tone: AlertTone.success,
                action: PosButton.secondary(
                  label: 'Pakai',
                  size: PosButtonSize.sm,
                  onPressed: () => setState(() => _ppu.text = '${m.portions}'),
                ),
              )
            else if (_c != null)
              Text(
                'Saran otomatis muncul setelah 2 kali beli $unit dicatat '
                'di menu Biaya dan ditautkan ke bahan ini.',
                style: PosText.caption,
              ),
          ] else ...[
            FieldRow(
              minColumnWidth: 200,
              children: [
                Expanded(
                  child: _number(_watt, 'Daya (lihat stiker)', suffix: 'W'),
                ),
                Expanded(
                  child: _number(_cook, 'Lama sekali pakai', suffix: 'menit'),
                ),
              ],
            ),
            FieldRow(
              minColumnWidth: 200,
              children: [
                Expanded(
                  child: _number(
                    _warmWatt,
                    'Daya hangat',
                    suffix: 'W',
                    helper: 'Opsional',
                    required: false,
                  ),
                ),
                Expanded(
                  child: _number(
                    _warmMin,
                    'Lama hangat',
                    suffix: 'menit',
                    helper: 'Opsional',
                    required: false,
                  ),
                ),
              ],
            ),
            _number(_ppc, 'Porsi per sekali pakai', suffix: 'porsi'),
            Text(
              'Khusus alat yang dipakai per batch. Kulkas dan lampu yang nyala terus '
              'tidak perlu diisi, sudah masuk biaya tetap lewat tagihan PLN. '
              'Tarif sekarang ${formatSen(tariff)}/kWh, bisa diubah di Laporan BEP > Atur BEP.',
              style: PosText.caption.copyWith(height: 1.4),
            ),
          ],
          if (_kind != ConsumableKind.ingredient) ...[
            OptionRow(
              label: 'Sudah termasuk sewa',
              caption: 'Tidak dihitung ke HPP, biayanya sudah ada di sewa.',
              checked: _inRent,
              onChanged: (v) => setState(() {
                _inRent = v;
                _edited = true;
              }),
            ),
            if (_inRent)
              _number(
                _quota,
                'Jatah per bulan (opsional)',
                suffix: yieldBased ? unit : 'kWh',
                helper: 'Kosongkan bila tanpa batas',
                required: false,
              ),
          ],
        ],
      ),
    );
  }
}
