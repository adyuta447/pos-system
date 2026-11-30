import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

import 'demo_seed.dart';
import 'providers.dart';

/// Build demo website (`--dart-define=DEMO=true`): langsung berisi data, tanpa setup awal.
const isDemoBuild = bool.fromEnvironment('DEMO');

/// Sekali per browser: tandai setup selesai lalu isi data contoh sebulan.
/// shortcut: seeder mengisi tgl 1 s.d. kemarin, jadi tanggal 1 tiap bulan datanya kosong; geser rentang bila mengganggu.
Future<void> bootDemo(ProviderContainer container) async {
  final settings = container.read(settingsRepositoryProvider);
  final current = await settings.get();
  if (current.setupDone) return;
  try {
    await seedDemoMonth(container.read(databaseProvider));
  } on StateError {
    // Data contoh sudah ada dari kunjungan sebelumnya.
  }
  await settings.save(current.copyWith(
    setupDone: true,
    storeName: 'Kopi Laris Nusantara',
    address: 'Jakarta Selatan',
    phone: '021 555 0102',
    userName: 'Kasir Demo',
  ));
}

/// Izin yang dicabut di build demo: menyentuh transaksi, katalog, pengaturan, dan printer sungguhan.
const demoLockedPermissions = {
  Permission.processSale,
  Permission.manageProducts,
  Permission.manageStock,
  Permission.manageSettings,
  Permission.managePrinter,
};

/// Indeks menu BEP di sidebar; laporan BEP dikunci di demo.
const demoLockedNavIndex = 4;

Future<void> showDemoLocked(BuildContext context) => showDialog<void>(
  context: context,
  builder: (d) => AlertDialog(
    icon: const Icon(LucideIcons.lock),
    title: const Text('Mode demo'),
    content: const Text('Fitur ini tidak tersedia di mode demo. Daftar untuk memakainya.'),
    actions: [
      TextButton(onPressed: () => Navigator.pop(d), child: const Text('Eksplor fitur lain')),
    ],
  ),
);
