import 'package:material_ui/material_ui.dart';

import 'pos_colors.dart';
import 'pos_spacing.dart';
import 'pos_text.dart';

/// [scheme] = tema warna (menjadi warna aktif [PosColors]). [brand] = warna merek toko (dari
/// logo); null = warna teks tema (gelap di Hangat/Terang, krem di Gelap). Dipakai komponen aksen
/// lewat [PosBrand]: tombol utama, menu aktif, pilihan terpilih, garis fokus.
ThemeData posTheme({PosScheme scheme = PosScheme.warm, Color? brand}) {
  PosColors.use(scheme);
  // Warna merek yang hampir sama dengan latar gelap tidak terlihat: pakai bawaan tema.
  final usable =
      brand != null &&
      !(scheme == PosScheme.dark && brand.computeLuminance() < 0.2);
  return _theme(usable ? brand : PosColors.ink);
}

/// Teks/ikon di atas warna merek: krem untuk warna gelap, hijau tua untuk warna terang.
Color onBrandColor(Color brand) =>
    brand.computeLuminance() > 0.5 ? PosColors.onLight : PosColors.onDark;

ThemeData _theme(Color brand) => ThemeData(
  brightness: PosColors.brightness,
  fontFamily: 'packages/${PosText.package}/${PosText.family}',
  colorScheme: ColorScheme.fromSeed(
    seedColor: brand,
    brightness: PosColors.brightness,
    primary: brand,
    onPrimary: onBrandColor(brand),
    surface: PosColors.surface,
    onSurface: PosColors.ink,
    error: PosColors.red,
  ),
  scaffoldBackgroundColor: PosColors.background,
  dividerTheme: DividerThemeData(color: PosColors.line, space: 1, thickness: 1),
  dialogTheme: DialogThemeData(
    backgroundColor: PosColors.background,
    surfaceTintColor: PosColors.background,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(PosRadius.field),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    // Cekung di atas permukaan timbul (kartu, dialog): pasangan 3D dari posRaised.
    fillColor: PosColors.background,
    labelStyle: TextStyle(color: PosColors.muted),
    floatingLabelStyle: TextStyle(color: brand),
    hintStyle: TextStyle(color: PosColors.muted, fontSize: 14),
    enabledBorder: _border(PosColors.line),
    focusedBorder: _border(brand),
    errorBorder: _border(PosColors.red),
    focusedErrorBorder: _border(PosColors.red),
    disabledBorder: _border(PosColors.line),
  ),
  checkboxTheme: CheckboxThemeData(
    fillColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.selected) ? PosColors.ink : null,
    ),
    side: BorderSide(color: PosColors.muted, width: 1.5),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
  ),
  switchTheme: SwitchThemeData(
    trackColor: WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.selected) ? brand : PosColors.subtle,
    ),
  ),
);

extension PosBrand on BuildContext {
  /// Warna merek aktif (bawaan hitam).
  Color get brand => Theme.of(this).colorScheme.primary;
  Color get onBrand => Theme.of(this).colorScheme.onPrimary;
}

OutlineInputBorder _border(Color c) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(PosRadius.field),
  borderSide: BorderSide(color: c),
);

/// Sisi atas permukaan timbul: token yang sedikit lebih terang dari kartu, jadi kartu tampak
/// disinari dari atas.
Color get posRaisedTop => PosColors.brightness == Brightness.dark
    ? PosColors.rowSelected
    : PosColors.subtle;

/// Permukaan timbul (3D tanpa bayangan): kartu, ubin, chip, dan pilihan aktif. [color] = isi rata (mis. warna
/// merek saat terpilih); null = gradasi [posRaisedTop] ke [PosColors.surface].
BoxDecoration posRaised({
  double radius = PosRadius.xl,
  Color? color,
  Color? border,
  double borderWidth = 1,
}) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [color ?? posRaisedTop, color ?? PosColors.surface],
  ),
  border: Border.all(
    color: border ?? color ?? PosColors.line,
    width: borderWidth,
  ),
  borderRadius: BorderRadius.circular(radius),
);

/// Kotak putih dengan garis tipis, dipakai kartu, tombol ikon, dan input.
BoxDecoration posOutlined([double radius = PosRadius.xl]) => BoxDecoration(
  color: PosColors.surface,
  border: Border.all(color: PosColors.line),
  borderRadius: BorderRadius.circular(radius),
);
