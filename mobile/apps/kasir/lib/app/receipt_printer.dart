import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_printer/pos_printer.dart';
import 'package:pos_ui/pos_ui.dart';

import 'logo_bytes_web.dart' if (dart.library.io) 'logo_bytes_io.dart';
import 'providers.dart';
import 'whatsapp_receipt_dialog.dart';
import 'whatsapp_sender.dart';

/// Messenger global supaya snackbar Cetak Ulang tetap tampil walau halaman sudah berganti.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

final receiptPrinterProvider = Provider<ReceiptPrinter>(ReceiptPrinter.new);

/// Navigator utama: dialog yang dibuka dari luar widget tree halaman (struk gagal, WhatsApp).
final rootNavigatorKey = GlobalKey<NavigatorState>();

/// Membuat struk lalu mengirimnya ke printer. Gagal cetak tidak melempar error:
/// muncul dialog dengan pilihan Cetak ulang atau kirim lewat WhatsApp (PRD: transaksi tetap tersimpan).
class ReceiptPrinter {
  ReceiptPrinter(this.ref);
  final Ref ref;
  var _dialogOpen = false;

  Future<bool> printTransaction(
    TransactionView trx, {
    bool copy = false,
  }) async {
    final store = await ref.read(settingsRepositoryProvider).get();
    return _send(
      store,
      ReceiptLayout.build(trx: trx, store: store, copy: copy),
      trx: trx,
      copy: copy,
    );
  }

  /// Tanya nomor pelanggan (kosong = nomor toko), lalu buka WhatsApp dengan isi struk.
  /// Kiriman ke nomor pelanggan dicatat di halaman WhatsApp; ke nomor toko sendiri tidak.
  Future<void> sendWhatsapp(
    TransactionView trx, {
    bool copy = false,
    String? phone,
  }) async {
    final store = await ref.read(settingsRepositoryProvider).get();
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    final qris = store.qrisImagePath;
    final target = await showPosDialog<WhatsappTarget>(
      context: context,
      builder: (_) => WhatsappReceiptDialog(
        storePhone: store.phone,
        initialPhone: phone,
        // Struk transaksi QRIS sudah lunas: jangan lampirkan QR bayar lagi.
        qrisAvailable: qris != null && trx.method != PaymentMethod.qrisManual,
      ),
    );
    if (target == null) return;
    final to = target.phone;
    await ref
        .read(whatsappSenderProvider)
        .open(
          to,
          ReceiptLayout.whatsappText(trx: trx, store: store, copy: copy),
          kind: WhatsappKind.receipt,
          transactionId: trx.id,
          receiptNo: trx.receiptNo,
          log: to != normalizeWhatsappNumber(store.phone),
          imagePath: target.withQris ? qris : null,
        );
  }

  /// Tes cetak memakai pengaturan [store] yang sedang diedit dan data contoh.
  Future<bool> printTest(StoreSettings store) => _send(
    store,
    ReceiptLayout.build(trx: ReceiptLayout.sample(store), store: store),
  );

  /// PRD: printer terakhir di-connect otomatis saat app dibuka.
  Future<void> autoConnect() async {
    final store = await ref.read(settingsRepositoryProvider).get();
    final address = store.printerAddress;
    if (address == null) return;
    try {
      await ref
          .read(printerServiceProvider)
          .connect(
            PrinterDevice(name: store.printerName ?? address, address: address),
          );
    } on Exception {
      // Dicoba lagi saat mencetak.
    }
  }

  /// [trx] diisi untuk struk transaksi (tes cetak tidak): untuk QRIS, dialog gagal menawarkan
  /// kirim lewat WhatsApp. Tunai tanpa printer terpasang selesai tanpa dialog.
  Future<bool> _send(
    StoreSettings store,
    List<ReceiptLine> lines, {
    TransactionView? trx,
    bool copy = false,
  }) async {
    final cash = trx?.method == PaymentMethod.cash;
    try {
      final address = store.printerAddress;
      // Toko tanpa printer: checkout tunai tidak perlu diganggu. Cetak ulang tetap memberi tahu.
      if (address == null && cash && !copy) return false;
      if (address == null) {
        throw const PrinterException('Pilih printer dulu di Pengaturan');
      }
      final logo = await readLogoBytes(store.logoPath);
      final bytes = await ReceiptBuilder(paper: store.paper)
          .build(lines, logo: logo);
      final service = ref.read(printerServiceProvider);
      await service.connect(
        PrinterDevice(name: store.printerName ?? address, address: address),
      );
      await service.printBytes(bytes);
      return true;
    } on Exception catch (e) {
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted && !_dialogOpen) {
        _dialogOpen = true;
        final action = await showPosDialog<_FailAction>(
          context: context,
          builder: (c) => IllustratedDialog(
            illustration: PosIllustration.warning,
            title: 'Struk gagal dicetak',
            body: Text(
              '${e is PrinterException ? e.message : e}.\nTenang, transaksinya tetap tersimpan.',
            ),
            extraAction: trx == null || cash
                ? null
                : PosButton.secondary(
                    label: 'Kirim struk ke WhatsApp',
                    icon: LucideIcons.messageCircle,
                    size: PosButtonSize.md,
                    onPressed: () => Navigator.pop(c, _FailAction.whatsapp),
                  ),
            actions: [
              PosButton.secondary(
                label: 'Tutup',
                size: PosButtonSize.md,
                onPressed: () => Navigator.pop(c, _FailAction.close),
              ),
              PosButton.primary(
                label: 'Cetak ulang',
                size: PosButtonSize.md,
                onPressed: () => Navigator.pop(c, _FailAction.retry),
              ),
            ],
          ),
        );
        _dialogOpen = false;
        switch (action) {
          case _FailAction.retry:
            return _send(store, lines, trx: trx, copy: copy);
          case _FailAction.whatsapp:
            await sendWhatsapp(trx!, copy: copy);
          case _FailAction.close || null:
        }
      }
      return false;
    }
  }
}

enum _FailAction { close, retry, whatsapp }
