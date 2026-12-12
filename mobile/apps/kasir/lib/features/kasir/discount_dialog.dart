import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/price_cut_fields.dart';
import 'cart_controller.dart';

/// Diskon untuk seluruh pesanan: persen atau rupiah dari subtotal.
class DiscountDialog extends ConsumerStatefulWidget {
  const DiscountDialog({super.key});

  @override
  ConsumerState<DiscountDialog> createState() => _DiscountDialogState();
}

class _DiscountDialogState extends ConsumerState<DiscountDialog> {
  static const _modes = [BatchMode.cutPercent, BatchMode.cutAmount];

  final _form = GlobalKey<FormState>();
  late final _current = ref.read(cartProvider).discount;
  late var _mode = _current?.mode ?? _modes.first;
  late final _value = TextEditingController(
    text: _current == null ? '' : formatThousands(_current.value),
  );

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _close(Discount? discount) {
    ref.read(cartProvider.notifier).setDiscount(discount);
    Navigator.pop(context);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    _close((mode: _mode, value: parseFormattedInt(_value.text)!));
  }

  String? _validate(String? text, int subtotal) {
    final value = parseFormattedInt(text) ?? 0;
    if (value <= 0) return 'Harus lebih dari 0';
    if (_mode == BatchMode.cutPercent) {
      return value > 100 ? 'Maksimal 100%' : null;
    }
    return value > subtotal ? 'Melebihi subtotal' : null;
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final draft = cart.copyWith(
      discount: (mode: _mode, value: parseFormattedInt(_value.text) ?? 0),
    );
    return PosFormDialog(
      compact: true,
      title: 'Diskon pesanan',
      maxWidth: 440,
      formKey: _form,
      dirty: _mode != (_current?.mode ?? _modes.first),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          PriceCutFields(
            label: 'Cara potong',
            modes: _modes,
            mode: _mode,
            controller: _value,
            autofocus: true,
            onModeChanged: (m) => setState(() => _mode = m),
            onChanged: () => setState(() {}),
            validator: (v) => _validate(v, cart.subtotal),
          ),
          if (_current != null)
            PosButton.ghost(
              label: 'Hapus diskon',
              icon: LucideIcons.trash2,
              size: PosButtonSize.sm,
              onPressed: () => _close(null),
            ),
        ],
      ),
      footer: CostPreview(
        label: 'Total bayar',
        value: formatRupiah(draft.total),
        rows: [
          ('Subtotal', formatRupiah(draft.subtotal)),
          ('Diskon', formatRupiah(-draft.discountAmount)),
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
          onPressed: _save,
        ),
      ],
    );
  }
}
