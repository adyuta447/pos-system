import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'providers.dart';
import 'qris_sharer.dart';
import 'receipt_printer.dart';
import 'whatsapp_image.dart';
import 'whatsapp_receipt_dialog.dart';

final whatsappSenderProvider = Provider<WhatsappSender>(WhatsappSender.new);

/// Satu pintu untuk membuka WhatsApp: struk, kirim ulang, dan pesan massal.
class WhatsappSender {
  WhatsappSender(this.ref);
  final Ref ref;

  /// Buka chat [phone] dengan [message] terisi (dan [imagePath] bila ada). Bila berhasil dibuka dan [log] true,
  /// dicatat di riwayat kirim. false bila nomor tidak valid atau WhatsApp gagal dibuka.
  Future<bool> open(
    String phone,
    String message, {
    required WhatsappKind kind,
    String? transactionId,
    String? receiptNo,
    bool log = true,
    String? imagePath,
  }) async {
    final to = normalizeWhatsappNumber(phone);
    final uri = to == null ? null : whatsappUri(to, message);
    var opened = false;
    if (to != null && imagePath != null) {
      // Gambar (QRIS) ikut terkirim: langsung ke chat bila bisa, kalau tidak lewat menu bagikan.
      opened = await sendWhatsappImage(
        phone: to,
        text: message,
        imagePath: imagePath,
      );
      if (!opened) {
        try {
          await ref
              .read(qrisSharerProvider)
              .share(imagePath: imagePath, text: message);
          opened = true;
        } on Exception {
          opened = false;
        }
      }
    } else if (uri != null) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } on Exception {
        opened = false;
      }
    }
    if (opened && log) {
      await ref
          .read(whatsappRepositoryProvider)
          .log(
            phone: to!,
            kind: kind,
            message: message,
            transactionId: transactionId,
            receiptNo: receiptNo,
          );
    }
    final context = rootNavigatorKey.currentContext;
    if (!opened && context != null && context.mounted) {
      await showNotice(
        context,
        title: 'WhatsApp gagal dibuka',
        message: uri == null
            ? 'Nomor ${displayPhone(phone)} sepertinya salah.'
            : 'Pastikan WhatsApp sudah terpasang.',
        error: true,
      );
    }
    return opened;
  }

  /// Kirim gambar QRIS toko beserta totalnya ke pelanggan: tanya nomornya, lalu buka chat
  /// WhatsApp dengan gambar terlampir. Dicatat di riwayat WhatsApp sebagai pesan.
  /// Mengembalikan nomor tujuan bila WhatsApp berhasil dibuka, null bila batal atau gagal.
  Future<String?> sendQris({
    required int total,
    required String imagePath,
  }) async {
    final store = await ref.read(settingsRepositoryProvider).get();
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return null;
    final target = await showPosDialog<WhatsappTarget>(
      context: context,
      builder: (_) => WhatsappReceiptDialog(
        storePhone: store.phone,
        title: 'Kirim QRIS ke WhatsApp',
        qrisAvailable: false,
      ),
    );
    if (target == null) return null;
    final where = store.storeName.isEmpty ? '' : ' di ${store.storeName}';
    final opened = await open(
      target.phone,
      'Total belanja$where ${formatRupiah(total)}. Silakan scan QRIS ini dan bayar sesuai total ya. '
      'Terima kasih.',
      kind: WhatsappKind.broadcast,
      imagePath: imagePath,
      log: target.phone != normalizeWhatsappNumber(store.phone),
    );
    return opened ? target.phone : null;
  }
}
