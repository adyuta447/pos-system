import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import 'branding.dart';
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

/// Urutan sama dengan cabang di router.
const _destinations = [
  PosNavItem(LucideIcons.shoppingCart, 'Kasir'),
  PosNavItem(LucideIcons.history, 'Riwayat'),
  PosNavItem(LucideIcons.wallet, 'Biaya'),
  PosNavItem(LucideIcons.package, 'Produk'),
  PosNavItem(LucideIcons.wheat, 'Bahan'),
  PosNavItem(LucideIcons.chartLine, 'BEP'),
  PosNavItem(LucideIcons.chartColumn, 'Laporan'),
  PosNavItem(LucideIcons.messageCircle, 'WhatsApp'),
];

/// Cabang Pengaturan; dibuka lewat foto profil, bukan menu.
const _settings = 8;

/// Bar bawah HP; sisanya ada di halaman Lainnya.
const _tabs = [0, 1, 3, 6];
const _others = [2, 4, 5, 7];

/// Posisi "halaman Lainnya" di riwayat tombol kembali.
const _morePage = -1;

class _HomeShellState extends ConsumerState<HomeShell> {
  var _more = false;

  /// Halaman yang dikunjungi lewat navigasi, untuk tombol kembali di HP.
  final _history = <int>[];

  int get _location => _more ? _morePage : widget.shell.currentIndex;

  /// Buka halaman Lainnya atau cabang [i].
  void _show(int i) {
    if (isDemoBuild &&
        i != _morePage &&
        widget.shell.route.branches[i].defaultRoute?.path == demoLockedPath) {
      showDemoLocked(context);
      return;
    }
    setState(() => _more = i == _morePage);
    if (i != _morePage) {
      widget.shell.goBranch(i, initialLocation: i == widget.shell.currentIndex);
    }
  }

  void _selectTab(int i) {
    if (i != _location) _history.add(_location);
    _show(i);
  }

  void _back() {
    // Halaman yang dibuka dari Lainnya kembali ke daftarnya dulu.
    if (!_more && !_tabs.contains(widget.shell.currentIndex)) {
      return _show(_morePage);
    }
    _show(_history.isEmpty ? 0 : _history.removeLast());
  }

  @override
  void didUpdateWidget(HomeShell old) {
    super.didUpdateWidget(old);
    // Pindah halaman dari luar bar (kartu BEP, notifikasi) menutup halaman Lainnya.
    if (old.shell.currentIndex != widget.shell.currentIndex) _more = false;
  }

  @override
  void initState() {
    super.initState();
    ref.read(receiptPrinterProvider).autoConnect();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider).value ?? const StoreSettings();
    final avatar = PosAvatar(
      name: s.userName,
      // Belum ada foto pengguna: pakai logo toko, bukan inisial.
      image: fileImage(s.userPhotoPath) ?? fileImage(s.logoPath),
      radius: 24,
    );
    final page = PageHeaderScope(
      end: const AppNotificationBell(),
      child: widget.shell,
    );
    if (PosBreakpoints.isPhone(context)) {
      final tab = _more ? -1 : _tabs.indexOf(widget.shell.currentIndex);
      return PopScope(
        canPop: _location == 0 && _history.isEmpty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: SafeArea(
            bottom: false,
            child: IndexedStack(
              index: _more ? 1 : 0,
              children: [
                page,
                _MorePage(onSelect: _show, avatar: avatar, name: s.userName),
              ],
            ),
          ),
          bottomNavigationBar: NavigationBar(
            backgroundColor: PosColors.surface,
            selectedIndex: tab < 0 ? _tabs.length : tab,
            onDestinationSelected: (i) =>
                _selectTab(i < _tabs.length ? _tabs[i] : _morePage),
            destinations: [
              for (final i in _tabs)
                NavigationDestination(
                  icon: Icon(_destinations[i].icon),
                  label: _destinations[i].label,
                ),
              const NavigationDestination(
                icon: Icon(LucideIcons.menu),
                label: 'Lainnya',
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      resizeToAvoidBottomInset:
          false, // keyboard menimpa layout; dialog menyesuaikan sendiri
      body: SafeArea(
        child: Row(
          children: [
            PosSidebar(
              items: _destinations,
              selected: widget.shell.currentIndex,
              onSelect: _show,
              logo: fileImage(s.logoPath),
              footer: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  ProfileButton(
                    avatar: avatar,
                    selected: widget.shell.currentIndex == _settings,
                    onTap: () => _show(_settings),
                  ),
                  Text(
                    'Bayarin',
                    style: PosText.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: page),
          ],
        ),
      ),
    );
  }
}

class _MorePage extends StatelessWidget {
  const _MorePage({
    required this.onSelect,
    required this.avatar,
    required this.name,
  });
  final ValueChanged<int> onSelect;
  final Widget avatar;
  final String name;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const PageHeader(title: 'Lainnya'),
      const Divider(),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: avatar,
              title: Text(name, style: PosText.itemName),
              subtitle: Text('Pengaturan', style: PosText.caption),
              trailing: const Icon(LucideIcons.chevronRight),
              onTap: () => onSelect(_settings),
            ),
            const SizedBox(height: 8),
            // Kartu besar dua kolom: semua fitur terlihat sekaligus.
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final i in _others)
                  LayoutBuilder(
                    builder: (context, _) => SizedBox(
                      width: (MediaQuery.sizeOf(context).width - 32 - 12) / 2,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onSelect(i),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: posOutlined(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 12,
                            children: [
                              Icon(
                                _destinations[i].icon,
                                size: 28,
                                color: PosColors.ink,
                              ),
                              Text(
                                _destinations[i].label,
                                style: PosText.itemName,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      const PoweredBy(),
    ],
  );
}
