import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

final qrisSharerProvider = Provider<QrisSharer>((_) => const QrisSharer());

/// Cadangan bila gambar tidak bisa dikirim langsung ke chat WhatsApp (WhatsApp tidak terpasang,
/// atau bukan Android): buka menu bagikan sistem dengan gambar dan teks; kasir memilih kontaknya.
class QrisSharer {
  const QrisSharer();

  Future<void> share({required String imagePath, required String text}) =>
      SharePlus.instance.share(
        ShareParams(files: [XFile(imagePath)], text: text),
      );
}
