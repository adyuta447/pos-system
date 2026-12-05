import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import 'demo_boot.dart';
import 'images.dart';
import 'notifications.dart';
import 'providers.dart';
import 'receipt_printer.dart';

/// Sidebar plus halaman terpilih; tiap halaman menyimpan state-nya saat berpindah.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  @override
  void initState() {
    super.initState();
    ref.read(receiptPrinterProvider).autoConnect();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider).value ?? const StoreSettings();
    return Scaffold(
      resizeToAvoidBottomInset:
          false, // keyboard menimpa layout; dialog menyesuaikan sendiri
      body: SafeArea(
        child: Row(
          children: [
            PosSidebar(
              items: const [
                PosNavItem(LucideIcons.shoppingCart, 'Kasir'),
                PosNavItem(LucideIcons.history, 'Riwayat'),
                PosNavItem(LucideIcons.wallet, 'Biaya'),
                PosNavItem(LucideIcons.package, 'Produk'),
                PosNavItem(LucideIcons.wheat, 'Bahan'),
                PosNavItem(LucideIcons.chartLine, 'BEP'),
                PosNavItem(LucideIcons.chartColumn, 'Laporan'),
                PosNavItem(LucideIcons.messageCircle, 'WhatsApp'),
              ],
              bottomItems: const [
                PosNavItem(LucideIcons.settings, 'Pengaturan'),
              ],
              selected: widget.shell.currentIndex,
              onSelect: (i) =>
                  isDemoBuild &&
                      widget.shell.route.branches[i].defaultRoute?.path ==
                          demoLockedPath
                  ? showDemoLocked(context)
                  : widget.shell.goBranch(
                      i,
                      initialLocation: i == widget.shell.currentIndex,
                    ),
              logo: fileImage(s.logoPath),
              // Belum ada foto pengguna: pakai logo toko, bukan inisial.
              footer: PosAvatar(
                name: s.userName,
                image: fileImage(s.userPhotoPath) ?? fileImage(s.logoPath),
                radius: 24,
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: PageHeaderScope(
                end: const AppNotificationBell(),
                child: widget.shell,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
