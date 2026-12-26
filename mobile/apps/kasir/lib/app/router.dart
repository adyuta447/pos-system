import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/aktivasi/aktivasi_page.dart';
import '../features/kasir/kasir_page.dart';
import '../features/kasir/payment_page.dart';
import '../features/laporan/laporan_bep_page.dart';
import '../features/laporan/laporan_page.dart';
import '../features/pengaturan/pengaturan_page.dart';
import '../features/pengeluaran/pengeluaran_page.dart';
import '../features/produk/bahan_page.dart';
import '../features/produk/event_harga_page.dart';
import '../features/produk/produk_page.dart';
import '../features/riwayat/riwayat_page.dart';
import '../features/setup/setup_page.dart';
import '../features/whatsapp/whatsapp_page.dart';
import 'demo_boot.dart';
import 'home_shell.dart';
import 'license/license.dart';
import 'license/license_controller.dart';
import 'receipt_printer.dart';
import 'providers.dart';

/// Tujuan redirect, atau null untuk tetap di [location].
String? appRedirect({
  required bool demo,
  required bool? setupDone,
  required LicenseStatus? status,
  required String location,
  bool confirming = false,
}) {
  if (setupDone == null || status == null) return null;
  final atAktivasi = location == '/aktivasi';
  // Setup awal dan pembayaran menulis data: hanya dengan lisensi aktif.
  if (!demo && !setupDone && status != LicenseStatus.active) {
    return atAktivasi ? null : '/aktivasi';
  }
  if (atAktivasi && status != LicenseStatus.none) {
    if (confirming) return null;
    return setupDone ? '/kasir' : '/setup';
  }
  if (location == '/bayar' && status != LicenseStatus.active) return '/kasir';
  final atSetup = location == '/setup';
  if (!setupDone && !atSetup) return '/setup';
  if (setupDone && atSetup) return '/kasir';
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  // Router dibuat sekali; perubahan setupDone atau lisensi hanya memicu redirect ulang.
  final setupDone = ValueNotifier<bool?>(
    ref.read(settingsProvider).value?.setupDone,
  );
  final status = ValueNotifier<LicenseStatus?>(ref.read(licenseStatusProvider));
  ref
    ..listen(
      settingsProvider,
      (_, next) => setupDone.value = next.value?.setupDone,
    )
    ..listen(licenseStatusProvider, (_, next) => status.value = next)
    ..onDispose(setupDone.dispose)
    ..onDispose(status.dispose);
  final flow = ref.watch(activationFlowProvider);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/kasir',
    refreshListenable: Listenable.merge([setupDone, status]),
    redirect: (_, state) => appRedirect(
      demo: isDemoBuild,
      setupDone: setupDone.value,
      status: status.value,
      location: state.matchedLocation,
      confirming: flow.confirming,
    ),
    routes: [
      GoRoute(path: '/aktivasi', builder: (_, _) => const AktivasiPage()),
      GoRoute(path: '/setup', builder: (_, _) => const SetupPage()),
      GoRoute(path: '/bayar', builder: (_, _) => const PaymentPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/kasir', builder: (_, _) => const KasirPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/riwayat', builder: (_, _) => const RiwayatPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pengeluaran',
                builder: (_, _) => const PengeluaranPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/produk', builder: (_, _) => const ProdukPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/bahan', builder: (_, _) => const BahanPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/laporan-bep',
                builder: (_, _) => const LaporanBepPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/laporan', builder: (_, _) => const LaporanPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/whatsapp',
                builder: (_, _) => const WhatsappPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pengaturan',
                builder: (_, _) => const PengaturanPage(),
              ),
            ],
          ),
          // Ditaruh setelah Pengaturan supaya nomor cabang lain tidak bergeser.
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/event-harga',
                builder: (_, _) => const EventHargaPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
