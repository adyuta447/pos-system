import 'package:material_ui/material_ui.dart';

import '../templates/splash_screen.dart';
import '../tokens/pos_colors.dart';

/// Dialog loading singkat dengan logo dan bar yang sama seperti [SplashScreen]. Tertutup sendiri
/// setelah [duration]; tidak bisa ditutup dengan sentuhan, jadi tidak ada ketukan beruntun.
Future<void> showPosLoading(BuildContext context, Duration duration) async {
  final nav = Navigator.of(context, rootNavigator: true);
  // Rute disimpan sendiri: bila sudah ditutup pihak lain (mis. kunci lisensi),
  // pop buta akan membuang halaman di bawahnya.
  final route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: DialogTheme.of(context).barrierColor ?? Colors.black54,
    themes: InheritedTheme.capture(from: context, to: nav.context),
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
  nav.push(route);
  await Future<void>.delayed(duration);
  if (route.isActive) nav.removeRoute(route);
}
