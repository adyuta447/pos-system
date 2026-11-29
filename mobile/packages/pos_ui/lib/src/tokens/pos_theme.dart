import 'package:material_ui/material_ui.dart';

import 'pos_colors.dart';
import 'pos_spacing.dart';
import 'pos_text.dart';

/// [brand] = warna merek toko (dari logo); null = hitam bawaan. Dipakai komponen aksen lewat
/// [PosBrand]: tombol utama, menu aktif, pilihan terpilih, garis fokus.
ThemeData posTheme({Color? brand}) => _theme(brand ?? PosColors.ink);

/// Teks/ikon di atas warna merek: putih untuk warna gelap, hitam untuk warna terang.
Color onBrandColor(Color brand) => brand.computeLuminance() > 0.5 ? PosColors.ink : Colors.white;

ThemeData _theme(Color brand) => ThemeData(
  fontFamily: 'packages/${PosText.package}/${PosText.family}',
  colorScheme: ColorScheme.fromSeed(
    seedColor: brand,
    primary: brand,
    onPrimary: onBrandColor(brand),
    surface: PosColors.surface,
    onSurface: PosColors.ink,
    error: PosColors.red,
  ),
  scaffoldBackgroundColor: PosColors.surface,
  dividerTheme: const DividerThemeData(color: PosColors.line, space: 1, thickness: 1),
  snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  dialogTheme: DialogThemeData(
    backgroundColor: PosColors.surface,
    surfaceTintColor: PosColors.surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PosRadius.xl)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    labelStyle: const TextStyle(color: PosColors.muted),
    floatingLabelStyle: TextStyle(color: brand),
    hintStyle: const TextStyle(color: PosColors.muted, fontSize: 14),
    enabledBorder: _border(PosColors.line),
    focusedBorder: _border(brand),
    errorBorder: _border(PosColors.red),
    focusedErrorBorder: _border(PosColors.red),
    disabledBorder: _border(PosColors.line),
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
  borderRadius: BorderRadius.circular(PosRadius.md),
  borderSide: BorderSide(color: c),
);

/// Kotak putih dengan garis tipis, dipakai kartu, tombol ikon, dan input.
BoxDecoration posOutlined([double radius = PosRadius.md]) => BoxDecoration(
  color: PosColors.surface,
  border: Border.all(color: PosColors.line),
  borderRadius: BorderRadius.circular(radius),
);
