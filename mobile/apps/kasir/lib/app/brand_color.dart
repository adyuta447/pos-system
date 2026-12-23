import 'package:material_ui/material_ui.dart';

/// Warna merek siap pakai dari logo: warna dominan, digelapkan secukupnya supaya teks putih
/// di atasnya tetap terbaca. Null bila logo gagal dibaca.
Future<int?> brandColorFromLogo(ImageProvider? logo) async {
  if (logo == null) return null;
  try {
    // fidelity: tetap dekat dengan warna asli logo, bukan versi pucat.
    final scheme = await ColorScheme.fromImageProvider(
      provider: logo,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    return scheme.primary.toARGB32();
  } on Exception {
    return null;
  }
}

/// Pilihan warna siap pakai (semua cukup gelap untuk teks putih). Null = hitam bawaan.
const brandPresets = <(String, int?)>[
  ('Hitam', null),
  ('Biru', 0xFF1F4E79),
  ('Teal', 0xFF00695C),
  ('Hijau', 0xFF2E7D32),
  ('Oranye', 0xFFB45309),
  ('Merah', 0xFFC62828),
  ('Pink', 0xFFAD1457),
  ('Ungu', 0xFF6A1B9A),
  ('Coklat', 0xFF5D4037),
];

/// RGB hex tanpa '#' untuk Excel, mis. '1F4E79'. Null = biru bawaan laporan.
String excelHex(int? argb) => ((argb ?? 0xFF1F4E79) & 0xFFFFFF)
    .toRadixString(16)
    .padLeft(6, '0')
    .toUpperCase();

/// Versi sangat muda dari warna (dicampur putih), untuk latar judul bagian di Excel.
String excelTintHex(int? argb, {double white = 0.85}) {
  final c = Color(argb ?? 0xFF1F4E79);
  int mix(double v) => (v * 255 * (1 - white) + 255 * white).round();
  return [
    mix(c.r),
    mix(c.g),
    mix(c.b),
  ].map((v) => v.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
}
