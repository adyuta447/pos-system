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
import 'tools_scope.dart';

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
  PosNavItem(LucideIcons.settings, 'Pengaturan'),
  PosNavItem(LucideIcons.badgePercent, 'Event Harga'),
];

/// Cabang Pengaturan; dibuka lewat foto profil, bukan menu.
const _settings = 8;

/// Halaman di luar router (nilai negatif): Lainnya (HP) dan Tools.
const _morePage = -1;
const _toolsPage = -2;

/// Biaya, Bahan, Event Harga, BEP, Laporan, WhatsApp: dikumpulkan di halaman Tools supaya menu
/// utama ringkas.
const _tools = [2, 4, 9, 5, 6, 7];

/// Sidebar tablet.
const _nav = [0, 1, 3, _toolsPage];

/// Bar bawah HP; Pengaturan ada di halaman Lainnya.
const _tabs = [0, 1, 3, _toolsPage];

const _descriptions = {
  2: 'Catat belanja bahan, sewa, gaji, dan biaya lain.',
  4: 'Bahan baku, gas, dan minyak beserta harganya.',
  5: 'Titik balik modal, untung bersih, dan arus kas.',
  6: 'Penjualan per hari, produk terlaris, dan grafiknya.',
  7: 'Struk dan pesan yang dikirim ke pelanggan.',
  9: 'Harga sementara untuk promo, harga normal tetap tersimpan.',
};

PosNavItem _item(int i) => i == _toolsPage
    ? const PosNavItem(LucideIcons.wrench, 'Tools')
    : _destinations[i];

class _HomeShellState extends ConsumerState<HomeShell> {
  /// [_morePage] / [_toolsPage] sedang tampil; null = cabang router.
  int? _hub;

  /// Halaman yang dikunjungi lewat navigasi, untuk tombol kembali di HP.
  final _history = <int>[];

  int get _location => _hub ?? widget.shell.currentIndex;

  /// Item navigasi yang menyala: halaman Tools dan isinya = Tools.
  int get _navKey {
    final i = _location;
    return i == _toolsPage || _tools.contains(i) ? _toolsPage : i;
  }

  /// Buka halaman Lainnya/Tools atau cabang [i].
  void _show(int i) {
    if (isDemoBuild &&
        i >= 0 &&
        widget.shell.route.branches[i].defaultRoute?.path == demoLockedPath) {
      showDemoLocked(context);
      return;
    }
    setState(() => _hub = i < 0 ? i : null);
    if (i >= 0) {
      widget.shell.goBranch(i, initialLocation: i == widget.shell.currentIndex);
    }
  }

  void _selectTab(int i) {
    if (i != _location) _history.add(_location);
    _show(i);
  }

  void _back() {
    // Halaman yang dibuka dari Tools/Lainnya kembali ke daftarnya dulu.
    final i = widget.shell.currentIndex;
    if (_hub == null && !_tabs.contains(i)) {
      return _show(_tools.contains(i) ? _toolsPage : _morePage);
    }
    _show(_history.isEmpty ? 0 : _history.removeLast());
  }

  @override
  void didUpdateWidget(HomeShell old) {
    super.didUpdateWidget(old);
    // Pindah halaman dari luar bar (kartu BEP, notifikasi) menutup Lainnya/Tools.
    if (old.shell.currentIndex != widget.shell.currentIndex) _hub = null;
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
      child: ToolsScope(open: () => _show(_toolsPage), child: widget.shell),
    );
    final tools = PageHeaderScope(
      end: const AppNotificationBell(),
      child: _ToolsPage(onSelect: _selectTab),
    );
    if (PosBreakpoints.isPhone(context)) {
      final tab = _hub == _morePage ? -1 : _tabs.indexOf(_navKey);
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
              index: switch (_hub) {
                _morePage => 1,
                _toolsPage => 2,
                _ => 0,
              },
              children: [
                page,
                _MorePage(onSelect: _show, avatar: avatar, name: s.userName),
                tools,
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
                  icon: Icon(_item(i).icon),
                  label: _item(i).label,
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
              items: [for (final i in _nav) _item(i)],
              selected: _nav.indexOf(_navKey),
              onSelect: (k) => _show(_nav[k]),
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
            Expanded(
              child: IndexedStack(
                index: _hub == _toolsPage ? 1 : 0,
                children: [page, tools],
              ),
            ),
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
          ],
        ),
      ),
      const PoweredBy(),
    ],
  );
}

/// Pintu masuk Biaya, Bahan, Event Harga, BEP, Laporan, dan WhatsApp.
class _ToolsPage extends StatelessWidget {
  const _ToolsPage({required this.onSelect});
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final side = PosBreakpoints.isPhone(context) ? 16.0 : 24.0;
    return Column(
      children: [
        const PageHeader(
          title: 'Tools',
          subtitle: 'Biaya, bahan, event harga, BEP, laporan, dan WhatsApp',
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(side, 8, side, side),
            child: MenuGrid(
              children: [
                for (final i in _tools)
                  MenuCard(
                    icon: _destinations[i].icon,
                    title: _destinations[i].label,
                    description: _descriptions[i]!,
                    onTap: () => onSelect(i),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
