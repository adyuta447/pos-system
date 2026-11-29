import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/format.dart';
import '../../app/providers.dart';

/// Penyesuaian stok manual dengan alasan; tercatat di log mutasi.
class StockDialog extends ConsumerStatefulWidget {
  const StockDialog({super.key, required this.product});
  final ProductView product;

  @override
  ConsumerState<StockDialog> createState() => _StockDialogState();
}

class _StockDialogState extends ConsumerState<StockDialog> {
  final _form = GlobalKey<FormState>();
  late final _stock = TextEditingController(text: '${widget.product.stock}');
  final _note = TextEditingController();
  final _amount = TextEditingController();
  var _reason = StockMovementType.restock;
  var _recordExpense = true;
  var _amountEdited = false;
  var _source = ExpensePaymentSource.cash;
  var _saving = false;

  @override
  void dispose() {
    _stock.dispose();
    _note.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _syncEstimatedAmount() {
    if (_amountEdited) return;
    final next = int.tryParse(_stock.text);
    final diff = next == null ? 0 : next - widget.product.stock;
    final hpp = widget.product.hpp;
    if (diff > 0 && hpp != null && hpp > 0) {
      final est = '${diff * hpp}';
      _amount.text = ThousandsInputFormatter()
          .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: est))
          .text;
    } else {
      _amount.clear();
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    try {
      final newStock = int.parse(_stock.text);
      final diff = newStock - widget.product.stock;
      await ref
          .read(catalogRepositoryProvider)
          .adjustStock(
            widget.product.id,
            newStock: newStock,
            reason: _reason,
            note: _note.text,
          );
      if (diff > 0 && _reason == StockMovementType.restock && _recordExpense) {
        await ref.read(expenseRepositoryProvider).save(
          category: 'Bahan baku',
          amount: parseFormattedInt(_amount.text) ?? 0,
          source: _source,
          date: DateTime.now(),
          item: 'Restok ${widget.product.name} (+$diff)',
          note: _note.text.trim(),
          costType: CostType.variable,
          qty: diff,
        );
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final next = int.tryParse(_stock.text);
    final diff = next == null ? 0 : next - p.stock;
    return PosFormDialog(
      title: 'Ubah stok ${p.name}',
      maxWidth: 440,
      body: Form(
        key: _form,
        child: Column(
          spacing: 16,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stok sekarang ${p.stock}${diff == 0 ? '' : ' → ${diff > 0 ? '+' : ''}$diff'}',
              style: PosText.bodyMuted,
            ),
            TextFormField(
              controller: _stock,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: const InputDecoration(labelText: 'Jumlah stok baru'),
              onChanged: (_) => setState(_syncEstimatedAmount),
              validator: (v) {
                if ((v ?? '').isEmpty) return 'Wajib diisi';
                return int.parse(v!) == p.stock ? 'Stok tidak berubah' : null;
              },
            ),
            DropdownButtonFormField<StockMovementType>(
              initialValue: _reason,
              decoration: const InputDecoration(labelText: 'Alasan'),
              dropdownColor: PosColors.surface,
              items: [
                for (final r in StockMovementType.manual)
                  DropdownMenuItem(value: r, child: Text(r.label)),
              ],
              onChanged: (r) => setState(() => _reason = r!),
            ),
            if (diff > 0 && _reason == StockMovementType.restock) ...[
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _recordExpense,
                title: Text('Catat juga ke Pengeluaran', style: PosText.body),
                subtitle: Text(
                  'Masuk ke Biaya Variabel / arus kas keluar.',
                  style: PosText.caption,
                ),
                onChanged: (v) => setState(() => _recordExpense = v ?? false),
              ),
              if (_recordExpense) ...[
                TextFormField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsInputFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'Nominal pembelian (Rp)',
                    prefixText: 'Rp ',
                  ),
                  onChanged: (_) => _amountEdited = true,
                  validator: (v) {
                    final n = parseFormattedInt(v) ?? 0;
                    return n <= 0 ? 'Nominal harus lebih dari 0' : null;
                  },
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Text('Sumber kas', style: PosText.subtitle),
                    PosSegmented(
                      labels: [for (final s in ExpensePaymentSource.values) s.label],
                      selected: ExpensePaymentSource.values.indexOf(_source),
                      onChanged: (i) => setState(() => _source = ExpensePaymentSource.values[i]),
                    ),
                  ],
                ),
              ],
            ],
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
            ),
          ],
        ),
      ),
      actions: [
        PosButton.secondary(
          label: 'Batal',
          size: PosButtonSize.md,
          onPressed: _saving ? null : () => Navigator.pop(context),
        ),
        PosButton.primary(
          label: _saving ? 'Menyimpan…' : 'Simpan',
          size: PosButtonSize.md,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}
