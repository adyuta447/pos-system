import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import '../../app/providers.dart';
import '../../app/receipt_printer.dart';
import '../../app/whatsapp_sender.dart';
import 'cart_controller.dart';
import 'checkout_controller.dart';

class PaymentPage extends ConsumerStatefulWidget {
  const PaymentPage({super.key});

  @override
  ConsumerState<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends ConsumerState<PaymentPage> {
  var _method = PaymentMethod.cash;
  var _received = 0;

  /// Nomor yang tadi dikirimi QRIS, dipakai lagi untuk kirim struk.
  String? _qrisPhone;

  /// Keranjang yang sedang dibayar; tetap tampil setelah keranjang dikosongkan oleh checkout.
  Cart? _paid;

  Future<void> _confirm() async {
    // Event selesai/mulai saat halaman ini terbuka: tampilkan total baru dulu, jangan simpan.
    if (ref.read(cartProvider.notifier).reprice()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harga berubah. Cek total baru, lalu konfirmasi lagi.'),
        ),
      );
      return;
    }
    final cart = ref.read(cartProvider);
    if (_method == PaymentMethod.qrisManual &&
        !await _askQrisPaid(cart.total)) {
      // Belum dibayar: kembali ke keranjang, tidak ada yang disimpan.
      if (mounted && _onTop) context.pop();
      return;
    }
    setState(() => _paid = cart);
    try {
      final trx = await ref
          .read(checkoutProvider.notifier)
          .pay(
            _method,
            received: _method == PaymentMethod.cash ? _received : null,
          );
      if (_qrisPhone case final phone?
          when trx.method == PaymentMethod.qrisManual) {
        // Tidak ditunggu: dialog berhasil harus muncul sebelum dialog gagal cetak.
        unawaited(
          ref
              .read(whatsappRepositoryProvider)
              .linkReceipt(
                phone: phone,
                transactionId: trx.id,
                receiptNo: trx.receiptNo,
              ),
        );
      }
      if (!mounted) return;
      await showPosDialog<void>(
        context: context,
        builder: (_) => _SuccessDialog(
          trx: trx,
          onSendReceipt: trx.method == PaymentMethod.qrisManual
              ? () => ref
                    .read(receiptPrinterProvider)
                    .sendWhatsapp(trx, phone: _qrisPhone)
              : null,
        ),
      );
      if (mounted && _onTop) context.pop();
    } on OutOfStockException catch (e) {
      if (!mounted) return;
      final name =
          cart.items
              .where((i) => i.productId == e.productId)
              .firstOrNull
              ?.name ??
          'Produk';
      final messenger = ScaffoldMessenger.of(context);
      if (_onTop) context.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Stok $name kurang. Transaksi batal, itemnya sudah ditandai di keranjang.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _paid = null);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Transaksi gagal disimpan. $e')));
    }
  }

  /// False juga saat halaman ini sedang ditutup paksa karena lisensi terkunci.
  bool get _onTop => ModalRoute.of(context)?.isCurrent ?? false;

  Future<bool> _askQrisPaid(int total) async {
    final paid = await showPosDialog<bool>(
      context: context,
      builder: (c) => IllustratedDialog(
        illustration: PosIllustration.paymentQris,
        title: 'Sudah dibayar?',
        body: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Cek dulu, dana ini sudah masuk ke rekening toko?'),
            const SizedBox(height: 8),
            PriceText(total, style: PosText.total),
          ],
        ),
        actions: [
          PosButton.secondary(
            label: 'Belum',
            onPressed: () => Navigator.pop(c, false),
          ),
          PosButton.primary(
            label: 'Sudah',
            onPressed: () => Navigator.pop(c, true),
          ),
        ],
      ),
    );
    return paid ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final Cart cart = _paid ?? ref.watch(cartProvider);
    final busy = _paid != null;
    final store = ref.watch(settingsProvider).value;
    // HP: ringkasan tidak tampil, jadi total ditulis di judul.
    final phone = PosBreakpoints.isPhone(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: SplitLayout(
          header: PageHeader(
            leading: IconButton(
              onPressed: busy ? null : () => context.pop(),
              icon: const Icon(LucideIcons.arrowLeft),
              color: PosColors.ink,
              tooltip: 'Kembali ke keranjang',
            ),
            title: 'Pembayaran',
            subtitle:
                '${cart.orderType}, ${cart.itemCount} item'
                '${phone ? ', ${formatRupiah(cart.total)}' : ''}',
          ),
          left: Padding(
            padding: EdgeInsets.all(phone ? 16 : 24),
            child: PaymentSheet(
              total: cart.total,
              method: _method,
              onMethodChanged: (m) => setState(() => _method = m),
              received: _received,
              onReceivedChanged: (v) => setState(() => _received = v),
              onConfirm: _confirm,
              busy: busy,
              onShareQris: store?.qrisImagePath == null
                  ? null
                  : () async {
                      final phone = await ref
                          .read(whatsappSenderProvider)
                          .sendQris(
                            total: cart.total,
                            imagePath: store!.qrisImagePath!,
                          );
                      if (phone != null) _qrisPhone = phone;
                    },
            ),
          ),
          right: _Summary(cart: cart),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.cart});
  final Cart cart;

  @override
  Widget build(BuildContext context) {
    final totals = cart.totals;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Row(
            children: [
              Text('Ringkasan', style: PosText.heading),
              const Spacer(),
              Text('${cart.itemCount} item', style: PosText.subtitle),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              for (final i in cart.items)
                LineItem(name: i.name, price: i.price, qty: i.qty),
            ],
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(20),
          child: TotalsSummary(
            subtotal: cart.subtotal,
            discount: cart.discountAmount,
            taxLabel: cart.taxLabel,
            tax: totals.tax,
            total: cart.total,
            deliveryFee: cart.orderType == deliveryOrderType
                ? cart.deliveryCharge
                : null,
          ),
        ),
      ],
    );
  }
}

class _SuccessDialog extends StatelessWidget {
  const _SuccessDialog({required this.trx, this.onSendReceipt});
  final TransactionView trx;
  final VoidCallback? onSendReceipt;

  @override
  Widget build(BuildContext context) {
    return IllustratedDialog(
      illustration: PosIllustration.paymentSuccess,
      title: 'Pembayaran berhasil',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${formatRupiah(trx.total)} lunas pakai ${trx.method.label}'),
          Text('No. struk ${trx.receiptNo}', style: PosText.caption),
          if (trx.method == PaymentMethod.cash) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: PosColors.subtle,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SummaryRow(
                'Kembalian',
                formatRupiah(trx.change),
                strong: true,
              ),
            ),
          ],
        ],
      ),
      extraAction: onSendReceipt == null
          ? null
          : PosButton.secondary(
              label: 'Kirim struk ke WhatsApp',
              icon: LucideIcons.messageCircle,
              size: PosButtonSize.md,
              onPressed: onSendReceipt,
            ),
      actions: [
        PosButton.primary(
          label: 'Transaksi baru',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
