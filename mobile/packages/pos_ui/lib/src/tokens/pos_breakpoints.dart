import 'package:material_ui/material_ui.dart';

abstract final class PosBreakpoints {
  static const tablet = 1200.0;
  static const phone = 600.0;

  static const narrow = 840.0;
  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tablet;
  static bool isPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width < phone;

  static bool isShort(BuildContext context) =>
      MediaQuery.sizeOf(context).height < 640;

  static double sidePanel(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w < 700
        ? 260
        : w < tablet
        ? 320
        : 380;
  }
}
