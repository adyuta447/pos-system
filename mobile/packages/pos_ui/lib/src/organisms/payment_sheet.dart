import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';

import '../atoms/pos_button.dart';
import '../molecules/amount_key.dart';
import '../molecules/payment_method_badge.dart';
import '../molecules/pos_segmented.dart';
import '../tokens/pos_colors.dart';
import '../tokens/pos_theme.dart';
import '../tokens/pos_text.dart';

class PaymentSheet extends StatelessWidget {
  final int total;
  final PaymentMethod method;
  final ValueChanged<PaymentMethod> onMethodChanged;
  final int received;
  final ValueChanged<int> onReceivedChanged;
  final VoidCallback onConfirm;
  final bool busy;

  /// Kirim gambar QRIS ke pelanggan (mis. lewat WhatsApp); null (gambar belum dipasang di
  /// Pengaturan) menyembunyikan tombolnya.
  final VoidCallback? onShareQris;
  const PaymentSheet({
    super.key,
    required this.total,
    required this.method,
    required this.onMethodChanged,
    required this.received,
    required this.onReceivedChanged,
    required this.onConfirm,
    this.busy = false,
    this.onShareQris,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 320,
          child: PosSegmented(
            labels: [for (final m in PaymentMethod.values) m.label],
            icons: [for (final m in PaymentMethod.values) m.icon],
            selected: method.index,
            onChanged: (i) => onMethodChanged(PaymentMethod.values[i]),
          ),
        ),
        const SizedBox(height: 20),
        Expanded(
          child: method == PaymentMethod.cash
              ? _CashInput(
                  total: total,
                  received: received,
                  onChanged: onReceivedChanged,
                )
              : _QrisInfo(total: total, onShare: onShareQris),
        ),
        const SizedBox(height: 16),
        PosButton.primary(
          label: busy ? 'Menyimpan…' : 'Konfirmasi pembayaran',
          expand: true,
          onPressed: busy || (method == PaymentMethod.cash && received < total)
              ? null
              : onConfirm,
        ),
      ],
    );
  }
}

class _CashInput extends StatelessWidget {
  final int total;
  final int received;
  final ValueChanged<int> onChanged;

  const _CashInput({
    required this.total,
    required this.received,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final enough = received >= total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Uang diterima', style: PosText.bodyMuted),
        const SizedBox(height: 4),
        FittedBox(child: Text(formatRupiah(received), style: PosText.amount)),
        const SizedBox(height: 6),
        Text(
          enough
              ? 'Kembalian ${formatRupiah(calculateChange(received: received, total: total))}'
              : 'Kurang ${formatRupiah(total - received)}',
          style: PosText.button.copyWith(
            color: enough ? PosColors.green : PosColors.red,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          spacing: 8,
          children: [
            for (final amount in quickCashAmounts)
              Expanded(
                child: _QuickCash(
                  label: amount == null ? 'Uang pas' : formatRupiah(amount),
                  selected: received == (amount ?? total),
                  onTap: () => onChanged(amount ?? total),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(child: _Keypad(onKey: _key)),
      ],
    );
  }

  void _key(String k) {
    if (k == '⌫') return onChanged(received ~/ 10);
    final next = int.parse('$received$k');
    if (next < 1000000000) onChanged(next);
  }
}

class _Keypad extends StatelessWidget {
  static const _grid = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['000', '0', '⌫'],
  ];
  static const _wide = [
    ['1', '2', '3', '4', '5', '6'],
    ['7', '8', '9', '000', '0', '⌫'],
  ];

  static const _gap = 8.0;
  final ValueChanged<String> onKey;
  const _Keypad({required this.onKey});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final rows = (c.maxHeight - 3 * _gap) / 4 >= 52 ? _grid : _wide;
        final keyHeight = math.min(
          72.0,
          (c.maxHeight - (rows.length - 1) * _gap) / rows.length,
        );
        return Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: _gap,
              children: [
                for (final row in rows)
                  SizedBox(
                    height: keyHeight,
                    child: Row(
                      spacing: _gap,
                      children: [
                        for (final k in row)
                          Expanded(child: AmountKey(k, onTap: () => onKey(k))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QrisInfo extends StatelessWidget {
  final int total;
  final VoidCallback? onShare;
  const _QrisInfo({required this.total, this.onShare});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total bayar', style: PosText.bodyMuted),
          const SizedBox(height: 4),
          Text(formatRupiah(total), style: PosText.amount),
          const SizedBox(height: 12),
          Text(
            onShare == null
                ? 'Minta pelanggan scan QRIS toko dan bayar sesuai total. Kalau dana sudah masuk, '
                      'ketuk Konfirmasi pembayaran. Pasang gambar QRIS di Pengaturan > Toko biar '
                      'bisa dikirim ke WhatsApp pelanggan.'
                : 'Minta pelanggan scan QRIS toko, atau kirim QRIS ke WhatsApp-nya. '
                      'Kalau dana sudah masuk, ketuk Konfirmasi pembayaran.',
            style: PosText.bodyMuted.copyWith(fontSize: 15, height: 1.5),
          ),
          if (onShare != null) ...[
            const SizedBox(height: 16),
            PosButton.secondary(
              label: 'Kirim QRIS ke pelanggan',
              icon: LucideIcons.share2,
              size: PosButtonSize.md,
              onPressed: onShare,
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickCash extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _QuickCash({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.brand : PosColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? context.brand : PosColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: PosText.bodyStrong.copyWith(
                    color: selected ? context.onBrand : PosColors.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
