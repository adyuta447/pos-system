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
  await settings.save(
    current.copyWith(
      setupDone: true,
      storeName: 'Kopi Laris Nusantara',
      address: 'Jakarta Selatan',
      phone: '021 555 0102',
      userName: 'Kasir Demo',
    ),
  );
}

/// Izin yang dicabut di build demo: menyentuh transaksi, katalog, pengaturan, dan printer sungguhan.
const demoLockedPermissions = {
  Permission.processSale,
  Permission.manageProducts,
  Permission.manageStock,
  Permission.manageSettings,
  Permission.managePrinter,
  Permission.manageExpenses,
};

/// Laporan BEP dikunci di demo; dicocokkan lewat rute supaya urutan menu bebas berubah.
const demoLockedPath = '/laporan-bep';

Future<void> showDemoLocked(BuildContext context) => showPosDialog<void>(
  context: context,
  builder: (d) => PosFormDialog(
    title: 'Mode demo',
    maxWidth: 440,
    body: Text(
      'Fitur ini belum aktif di mode demo. Daftar dulu biar bisa dipakai.',
      style: PosText.bodyMuted.copyWith(height: 1.5),
    ),
    actions: [
      PosButton.primary(
        label: 'Coba fitur lain',
        size: PosButtonSize.md,
        onPressed: () => Navigator.pop(d),
      ),
    ],
  ),
);
