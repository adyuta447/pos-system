import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dimatikan di test: plugin audio tidak ada di sana.
@visibleForTesting
var saleSoundEnabled = true;

/// Suara cha-ching saat transaksi selesai. Volume setengah supaya tidak mengagetkan pelanggan.
/// Gagal bunyi (tanpa speaker, platform tanpa audio) tidak boleh mengganggu transaksi.
final saleSoundProvider = Provider<Future<void> Function()>((ref) {
  AudioPlayer? player;
  ref.onDispose(() => player?.dispose());
  return () async {
    if (!saleSoundEnabled) return;
    try {
      player ??= AudioPlayer();
      await player!.play(AssetSource('sounds/cha_ching.mp3'), volume: 0.5);
    } on Object catch (e) {
      debugPrint('Suara transaksi gagal: $e');
    }
  };
});
