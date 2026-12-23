import 'package:material_ui/material_ui.dart';

import '../templates/splash_screen.dart';
import '../tokens/pos_colors.dart';

/// Dialog loading singkat dengan logo dan bar yang sama seperti [SplashScreen]. Tertutup sendiri
/// setelah [duration]; tidak bisa ditutup dengan sentuhan, jadi tidak ada ketukan beruntun.
Future<void> showPosLoading(BuildContext context, Duration duration) async {
  final nav = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: PosColors.background,
        insetPadding: const EdgeInsets.all(24),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 56, vertical: 40),
          child: SplashBrand(scale: 0.55, status: 'Memproses…'),
        ),
      ),
    ),
  );
  await Future<void>.delayed(duration);
  nav.pop();
}
