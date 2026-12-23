import 'package:material_ui/material_ui.dart';

import 'pos_colors.dart';

abstract final class PosText {
  static const family = 'Inter';
  static const package = 'pos_ui';

  static TextStyle get _base =>
      TextStyle(fontFamily: family, package: package, color: PosColors.ink);

  static TextStyle get heading =>
      _base.copyWith(fontSize: 16, fontWeight: FontWeight.w600);
  static TextStyle get title =>
      _base.copyWith(fontSize: 18, fontWeight: FontWeight.w600);
  static TextStyle get subtitle =>
      _base.copyWith(fontSize: 13, color: PosColors.muted);
  static TextStyle get body => _base.copyWith(fontSize: 14);
  static TextStyle get bodyStrong =>
      _base.copyWith(fontSize: 14, fontWeight: FontWeight.w600);
  static TextStyle get bodyMuted =>
      _base.copyWith(fontSize: 14, color: PosColors.muted);
  static TextStyle get label => _base.copyWith(
    fontSize: 12.5,
    color: PosColors.muted,
    fontWeight: FontWeight.w500,
  );
  static TextStyle get caption =>
      _base.copyWith(fontSize: 12.5, color: PosColors.muted);
  static TextStyle get itemName =>
      _base.copyWith(fontSize: 15, fontWeight: FontWeight.w500, height: 1.3);
  static TextStyle get price =>
      _base.copyWith(fontSize: 15, fontWeight: FontWeight.w700);
  static TextStyle get button =>
      _base.copyWith(fontSize: 16, fontWeight: FontWeight.w600);

  static TextStyle get total =>
      _base.copyWith(fontSize: 28, fontWeight: FontWeight.w700);
  static TextStyle get totalLabel =>
      _base.copyWith(fontSize: 17, fontWeight: FontWeight.w600);
  static TextStyle get dialogTitle =>
      _base.copyWith(fontSize: 20, fontWeight: FontWeight.w700);
  static TextStyle get amount =>
      _base.copyWith(fontSize: 32, fontWeight: FontWeight.w700);
}
