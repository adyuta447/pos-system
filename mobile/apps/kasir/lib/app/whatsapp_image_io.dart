import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const _channel = MethodChannel('pos_kasir/whatsapp');

/// Buka chat WhatsApp [phone] (628…) dengan gambar dan [text] sebagai keterangannya.
/// Link wa.me tidak bisa membawa gambar, jadi Android membukanya lewat intent langsung ke
/// WhatsApp. false bila bukan Android, WhatsApp tidak terpasang, atau file tidak ada.
Future<bool> sendWhatsappImage({
  required String phone,
  required String text,
  required String imagePath,
}) async {
  if (!Platform.isAndroid) return false;
  final source = File(imagePath);
  if (!source.existsSync()) return false;
  // Disalin ke cache: hanya folder itu yang dibuka FileProvider ke aplikasi lain.
  final cache = await getTemporaryDirectory();
  final ext = imagePath.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
  final copy = await source.copy('${cache.path}/qris_share.$ext');
  try {
    return await _channel.invokeMethod<bool>('sendImage', {
          'phone': phone,
          'text': text,
          'path': copy.path,
        }) ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
