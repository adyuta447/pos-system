import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/providers.dart';

typedef DeliveryChanged = void Function(int? fee, String? courier);

/// Kurir bawaan + kurir buatan toko, dalam urutan tampil.
List<String> couriersOf(StoreSettings? s) => [
  ...deliveryCouriers,
  ...?s?.customCouriers,
];

/// Delivery: ongkir lalu kurir, keduanya wajib (ongkir boleh 0). Ongkir ditagih ke pelanggan dan
/// ikut total; kurir bisa menambah buatan sendiri. [feeEditable] false = ongkir sudah ditagih
/// di struk (order lama di Riwayat), hanya kurir yang bisa diubah.
class DeliveryFields extends ConsumerStatefulWidget {
  const DeliveryFields({
    super.key,
    required this.fee,
    required this.courier,
    required this.onChanged,
    this.feeEditable = true,
  });
  final bool feeEditable;
  final int? fee;
  final String? courier;
  final DeliveryChanged onChanged;

  @override
  ConsumerState<DeliveryFields> createState() => _DeliveryFieldsState();
}

class _DeliveryFieldsState extends ConsumerState<DeliveryFields> {
  late final _fee = TextEditingController(
    text: widget.fee == null ? '' : formatThousands(widget.fee!),
  );
  List<int> _recent = const [];

  @override
  void initState() {
    super.initState();
    ref.read(transactionRepositoryProvider).recentDeliveryFees().then((v) {
      if (mounted) setState(() => _recent = v);
    });
  }

  @override
  void didUpdateWidget(DeliveryFields old) {
    super.didUpdateWidget(old);
    // Keranjang dikosongkan setelah bayar: kosongkan juga field-nya.
    if (widget.fee == null && _fee.text.isNotEmpty) _fee.clear();
  }

  @override
  void dispose() {
    _fee.dispose();
    super.dispose();
  }

  void _setFee(int fee) {
    _fee.text = formatThousands(fee);
    widget.onChanged(fee, widget.courier);
  }

  Future<void> _saveCouriers(List<String> custom) async {
    final repo = ref.read(settingsRepositoryProvider);
    await repo.save((await repo.get()).copyWith(customCouriers: custom));
  }

  Future<void> _add(List<String> all) async {
    final name = await showPosDialog<String>(
      context: context,
      builder: (_) => _CourierDialog(existing: all),
    );
    if (name == null) return;
    final custom = ref.read(settingsProvider).value?.customCouriers ?? const [];
    await _saveCouriers([...custom, name]);
    widget.onChanged(parseFormattedInt(_fee.text), name);
  }

  Future<void> _remove(String name) async {
    final ok = await showConfirm(
      context,
      title: 'Hapus kurir $name?',
      message: 'Order lama yang pakai kurir ini tetap aman.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!ok) return;
    final custom = ref.read(settingsProvider).value?.customCouriers ?? const [];
    await _saveCouriers([
      for (final c in custom)
        if (c != name) c,
    ]);
    if (widget.courier == name) {
      widget.onChanged(parseFormattedInt(_fee.text), null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fee = widget.feeEditable ? parseFormattedInt(_fee.text) : widget.fee;
    final settings = ref.watch(settingsProvider).value;
    final couriers = couriersOf(settings);
    final custom = settings?.customCouriers ?? const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        if (widget.feeEditable) ...[
          Text('Ongkir dibayar pelanggan', style: PosText.label),
          TextField(
            controller: _fee,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.right,
            inputFormatters: [ThousandsInputFormatter(maxDigits: 7)],
            decoration: const InputDecoration(
              hintText: '0',
              prefixText: 'Rp ',
              isDense: true,
            ),
            onChanged: (_) =>
                widget.onChanged(parseFormattedInt(_fee.text), widget.courier),
          ),
          if (_recent.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final f in _recent)
                  PosChoiceChip(
                    label: formatThousands(f),
                    selected: fee == f,
                    onTap: () => _setFee(f),
                  ),
              ],
            ),
          const SizedBox(height: 4),
        ],
        Text('Kurir (wajib)', style: PosText.label),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final c in couriers)
              PosChoiceChip(
                label: c,
                selected: widget.courier == c,
                onTap: () => widget.onChanged(fee, c),
                onLongPress: custom.contains(c) ? () => _remove(c) : null,
              ),
            PosChoiceChip(
              label: 'Kurir baru',
              icon: LucideIcons.plus,
              selected: false,
              onTap: () => _add(couriers),
            ),
          ],
        ),
        if (custom.isNotEmpty)
          Text(
            'Tekan lama kurir buatanmu untuk menghapus.',
            style: PosText.caption,
          ),
      ],
    );
  }
}

/// Pop dengan nama kurir baru.
class _CourierDialog extends StatefulWidget {
  const _CourierDialog({required this.existing});
  final List<String> existing;

  @override
  State<_CourierDialog> createState() => _CourierDialogState();
}

class _CourierDialogState extends State<_CourierDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => PosFormDialog(
    title: 'Kurir baru',
    formKey: _form,
    maxWidth: 400,
    body: TextFormField(
      controller: _name,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(
        labelText: 'Nama kurir',
        hintText: 'Misalnya ShopeeFood, Kurir Toko',
      ),
      onFieldSubmitted: (_) => _save(),
      validator: (v) {
        final n = (v ?? '').trim();
        if (n.isEmpty) return 'Nama wajib diisi';
        if (widget.existing.any((c) => c.toLowerCase() == n.toLowerCase())) {
          return 'Kurir sudah ada';
        }
        return null;
      },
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
