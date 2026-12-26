import 'package:material_ui/material_ui.dart';

const _dark = PosPalette(
  brightness: Brightness.dark,
  ink: Color(0xFFF5F5F5),
  muted: Color(0xFFB3B3B3),
  line: Color(0xFF3B4350),
  subtle: Color(0xFF1C2128),
  row: Color(0xFF282E38),
  rowSelected: Color(0xFF3E4756),
  surface: Color(0xFF2E3541),
  background: Color(0xFF222831),
  disabled: Color(0xFF4C5663),
  green: Color(0xFF5BC27A),
  greenBg: Color(0xFF213B30),
  red: Color(0xFFFF7A70),
  redBg: Color(0xFF3F262B),
  amber: Color(0xFFE0963A),
  amberBg: Color(0xFF3D3220),
  avatarBg: Color(0xFF3A4350),
  avatarFg: Color(0xFFF5F5F5),
);
const _light = PosPalette(
  brightness: Brightness.light,
  ink: Color(0xFF111111),
  muted: Color(0xFF5C5C5C),
  line: Color(0x99E3D5BF),
  subtle: Color(0xFFF8F0E3),
  row: Color(0xFFFAF2E7),
  rowSelected: Color(0xFFE9DDC7),
  surface: Color(0xFFF4EADB),
  background: Color(0xFFFFFAF3),
  disabled: Color(0xFFCDBFA8),
  green: Color(0xFF2E7D32),
  greenBg: Color(0xFFDCEBD3),
  red: Color(0xFFC62828),
  redBg: Color(0xFFF6D8D0),
  amber: Color(0xFFA55704),
  amberBg: Color(0xFFF5E1BF),
  avatarBg: Color(0xFFE6DCCB),
  avatarFg: Color(0xFF111111),
);

const _warm = PosPalette(
  brightness: Brightness.light,
  ink: Color(0xFF09251C),
  muted: Color(0xFF3F4F46),
  line: Color(
    0x99E6CAB0,
  ), // 60% opasitas: garis tipis di tema terang, rona tetap.
  subtle: Color(0xFFFAE3D2),
  row: Color(0xFFFBE5D4),
  rowSelected: Color(0xFFEFCAAE),
  surface: Color(0xFFF7DCC8),
  background: Color(0xFFFDEBDD),
  disabled: Color(0xFFD9BFA9),
  green: Color(0xFF1F6B3A),
  greenBg: Color(0xFFDCE8C8),
  red: Color(0xFFB3261E),
  redBg: Color(0xFFF6CBBB),
  amber: Color(0xFFA55704),
  amberBg: Color(0xFFF6D9AE),
  avatarBg: Color(0xFFF4C6A5),
  avatarFg: Color(0xFF7A3410),
);

/// Warna aktif. Berubah lewat [use] (dipanggil [posTheme]); aplikasi membangun ulang seluruh
/// pohon widget saat tema diganti, jadi semua pembacaan di bawah ikut warna baru.
abstract final class PosColors {
  static PosScheme _scheme = PosScheme.warm;
  static PosPalette _p = _warm;

  static Color get amber => _p.amber;

  static Color get amberBg => _p.amberBg;

  static Color get avatarBg => _p.avatarBg;
  static Color get avatarFg => _p.avatarFg;

  /// Latar halaman (di belakang kartu, tabel, dan panel).
  static Color get background => _p.background;

  static Brightness get brightness => _p.brightness;

  static Color get disabled => _p.disabled;

  static Color get green => _p.green;
  static Color get greenBg => _p.greenBg;

  /// Teks utama dan aksi utama.
  static Color get ink => _p.ink;

  static Color get line => _p.line;

  /// Teks sekunder, kontras ≥4,5:1 di latar dan kartu.
  static Color get muted => _p.muted;

  /// Teks di atas warna merek gelap dan terang. Hangat: hijau tua dan krem; Terang dan Gelap:
  /// hitam dan putih netral.
  static Color get onDark => _scheme == PosScheme.warm
      ? const Color(0xFFF8EADC)
      : const Color(0xFFF5F5F5);

  static Color get onLight => _scheme == PosScheme.warm
      ? const Color(0xFF09251C)
      : const Color(0xFF111111);

  /// Teks di atas warna status solid (merah, hijau, amber): putih di terang, gelap di tema gelap.
  static Color get onStatus =>
      _p.brightness == Brightness.dark ? onLight : Colors.white;
  static Color get red => _p.red;
  static Color get redBg => _p.redBg;

  /// Baris tabel: dekat dengan latar. Baris terpilih lebih menonjol: lebih terang di tema Gelap,
  /// lebih gelap di Hangat dan Terang.
  static Color get row => _p.row;
  static Color get rowSelected => _p.rowSelected;
  static PosScheme get scheme => _scheme;
  static Color get subtle => _p.subtle;

  /// Kartu, tabel, dialog, dan isian.
  static Color get surface => _p.surface;
  static void use(PosScheme s) {
    _scheme = s;
    _p = switch (s) {
      PosScheme.warm => _warm,
      PosScheme.light => _light,
      PosScheme.dark => _dark,
    };
  }
}

class PosPalette {
  final Brightness brightness;
  final Color ink,
      muted,
      line,
      subtle,
      row,
      rowSelected,
      surface,
      background,
      disabled;
  final Color green, greenBg, red, redBg, amber, amberBg;
  final Color avatarBg, avatarFg;
  const PosPalette({
    required this.brightness,
    required this.ink,
    required this.muted,
    required this.line,
    required this.subtle,
    required this.row,
    required this.rowSelected,
    required this.surface,
    required this.background,
    required this.disabled,
    required this.green,
    required this.greenBg,
    required this.red,
    required this.redBg,
    required this.amber,
    required this.amberBg,
    required this.avatarBg,
    required this.avatarFg,
  });
}

/// Tema warna aplikasi. Warm dan Terang: kartu dan tombol sedikit lebih gelap dari latar.
/// Gelap: kartu lebih terang dari latar.
enum PosScheme {
  warm('warm', 'Hangat'),
  light('light', 'Terang'),
  dark('dark', 'Gelap');

  final String dbValue;
  final String label;
  const PosScheme(this.dbValue, this.label);
  static PosScheme fromDb(String? v) =>
      values.firstWhere((s) => s.dbValue == v, orElse: () => warm);
}
