import 'package:material_ui/material_ui.dart';

abstract final class PosBreakpoints {
  static const tablet = 1200.0;

  /// Di bawah ini tata letak HP: satu kolom, navigasi bawah, form selayar penuh.
  static const phone = 600.0;

  static bool isPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width < phone;

  /// Tablet berdiri / layar kecil: panel samping tidak muat berdampingan dengan daftar.
  static const narrow = 840.0;

  /// Layar pendek (tablet landscape kecil): isi dirapatkan supaya muat.
  static bool isShort(BuildContext context) =>
      MediaQuery.sizeOf(context).height < 640;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tablet;

  static double sidePanel(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w < 700
        ? 260
        : w < tablet
        ? 320
        : 380;
  }
}
