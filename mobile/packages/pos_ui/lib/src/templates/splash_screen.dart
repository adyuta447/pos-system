import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/pos_colors.dart';
import '../tokens/pos_text.dart';
import '../tokens/pos_theme.dart';

/// Layar pembuka: logo muncul membesar pelan, nama aplikasi, lalu bar muat tipis. Dipakai selama
/// pengaturan dimuat dan saat data contoh disiapkan ([message] menggantikan tagline, [status]
/// menulis tahap yang sedang berjalan di bawah bar).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.message, this.status});
  final String? message;
  final String? status;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: PosColors.background,
    body: Center(
      child: SplashBrand(message: message, status: status),
    ),
  );
}

/// Logo, nama, tagline, dan bar muat yang sama untuk layar pembuka dan dialog loading
/// ([scale] < 1 untuk versi dialog).
class SplashBrand extends StatelessWidget {
  const SplashBrand({super.key, this.message, this.status, this.scale = 1});
  final String? message;
  final String? status;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: 0.88 + 0.12 * t, child: child),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 144 * scale,
            height: 144 * scale,
            decoration: BoxDecoration(
              color: context.brand,
              borderRadius: BorderRadius.circular(40 * scale),
              boxShadow: [
                BoxShadow(
                  color: context.brand.withValues(alpha: 0.25),
                  blurRadius: 48 * scale,
                  offset: Offset(0, 18 * scale),
                ),
              ],
            ),
            child: Icon(
              LucideIcons.store,
              size: 72 * scale,
              color: context.onBrand,
            ),
          ),
          SizedBox(height: 32 * scale),
          Text(
            'Bayarin',
            style: PosText.heading.copyWith(fontSize: 36 * scale),
          ),
          SizedBox(height: 6 * scale),
          Text(
            message ?? 'Kasir sederhana untuk UMKM',
            style: PosText.bodyMuted.copyWith(
              fontSize: 16 * scale.clamp(0.8, 1),
            ),
          ),
          SizedBox(height: 44 * scale),
          SizedBox(
            width: 200 * scale,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                minHeight: 6,
                color: context.brand,
                backgroundColor: PosColors.line,
              ),
            ),
          ),
          if (status case final st?) ...[
            SizedBox(height: 16 * scale),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                st,
                key: ValueKey(st),
                style: PosText.caption.copyWith(
                  fontSize: 14 * scale.clamp(0.8, 1),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
