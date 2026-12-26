import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_kasir/app/api/pos_api.dart';
import 'package:pos_kasir/app/demo_boot.dart';
import 'package:pos_kasir/app/license/license.dart';
import 'package:pos_kasir/app/license/license_controller.dart';
import 'package:pos_kasir/app/license/license_store.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/app/router.dart';
import 'package:pos_kasir/features/kasir/payment_page.dart';
import 'package:pos_kasir/main.dart';
import 'package:pos_ui/pos_ui.dart';

import 'helpers.dart';

final _expired = testLicense().copyWith(expiresAt: '2026-01-01');

MockClient _server() => MockClient(
  (_) async => http.Response(
    jsonEncode({
      'data': {
        'branch_id': 'branch-1',
        'branch_name': 'Cabang Uji',
        'umkm_name': 'UMKM Uji',
        'expires_at': '2099-01-31',
        'sync_token': 'new-token',
      },
    }),
    200,
  ),
);

Future<PosDatabase> _seed(WidgetTester t, {bool setupDone = true}) async {
  final db = PosDatabase(NativeDatabase.memory());
  await t.runAsync(() async {
    await LocalSettingsRepository(db)
        .save(StoreSettings(setupDone: setupDone, storeName: 'Warung'));
    final catalog = LocalCatalogRepository(db);
    final category = await catalog.saveCategory(name: 'Minuman');
    await catalog.saveProduct(
      ProductView(
        id: '',
        name: 'Kopi Susu',
        categoryId: category,
        price: 18000,
        stock: 5,
      ),
      isNew: true,
    );
    await LocalExpenseRepository(db).save(
      category: 'Bahan baku',
      amount: 25000,
      source: ExpensePaymentSource.cash,
      date: DateTime.now(),
      item: 'Susu UHT',
      note: '',
      costType: CostType.variable,
      qty: 1,
    );
  });
  return db;
}

Future<ProviderContainer> _launch(
  WidgetTester t,
  PosDatabase db,
  LicenseEntry? license, {
  DateTime Function()? clock,
}) async {
  t.view.physicalSize = const Size(1280, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        licenseStoreProvider.overrideWithValue(MemoryLicenseStore(license)),
        posApiProvider.overrideWithValue(
          PosApi(_server(), baseUrl: 'http://test'),
        ),
        if (clock != null) clockProvider.overrideWithValue(clock),
      ],
      child: const KasirApp(splashMinimum: Duration.zero),
    ),
  );
  await settle(t);
  return ProviderScope.containerOf(t.element(find.byType(KasirApp)));
}

Future<void> _go(WidgetTester t, ProviderContainer c, String path) async {
  c.read(routerProvider).go(path);
  await settle(t);
}

Future<void> _close(WidgetTester t, PosDatabase db) async {
  await t.pumpWidget(const SizedBox());
  unawaited(db.close());
  await t.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await loadInter();
  });

  test(
    'permissionsProvider removes licenseLockedPermissions unless active',
    () {
      for (final status in [...LicenseStatus.values, null]) {
        final c = ProviderContainer(
          overrides: [licenseStatusProvider.overrideWithValue(status)],
        );
        addTearDown(c.dispose);
        expect(
          c.read(permissionsProvider),
          status == LicenseStatus.active
              ? Permission.values.toSet()
              : Permission.values.toSet().difference(licenseLockedPermissions),
          reason: '$status',
        );
      }
      expect(licenseLockedPermissions, contains(Permission.manageExpenses));
      expect(licenseLockedPermissions, isNot(contains(Permission.viewReports)));
    },
  );

  test('license status never locks the demo build', () {
    for (final status in [...LicenseStatus.values, null]) {
      expect(
        permissionsFor(demo: true, status: status),
        Permission.values.toSet().difference(demoLockedPermissions),
        reason: '$status',
      );
    }
    // Broadcast, ubah ongkir, dan modal dari notifikasi: hanya lisensi yang mengunci.
    expect(licenseLockedPermissions, contains(Permission.writeData));
    expect(demoLockedPermissions, isNot(contains(Permission.writeData)));
    expect(
      permissionsFor(demo: false, status: LicenseStatus.expired),
      isNot(contains(Permission.writeData)),
    );
  });

  test('unlicensed device cannot reach Setup awal or Bayar', () {
    String? go(String location, LicenseStatus status, bool setupDone) =>
        appRedirect(
          demo: false,
          setupDone: setupDone,
          status: status,
          location: location,
        );
    for (final s in [LicenseStatus.expired, LicenseStatus.revoked]) {
      expect(go('/setup', s, false), '/aktivasi');
      expect(go('/aktivasi', s, false), isNull);
      expect(go('/bayar', s, true), '/kasir');
    }
    expect(go('/bayar', LicenseStatus.active, true), isNull);
  });

  testWidgets('expired license shows Lisensi habis on Kasir and hides Bayar', (
    t,
  ) async {
    final db = await _seed(t);
    final c = await _launch(t, db, _expired);
    expect(find.text('Lisensi habis'), findsOneWidget);
    expect(
      find.text('Data lama tetap bisa dilihat di Riwayat dan Laporan.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextField, 'License key'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Bayar( |$)')), findsNothing);
    expect(find.text('Kopi Susu'), findsNothing);

    await _go(t, c, '/bayar');
    expect(find.byType(PaymentPage), findsNothing);
    expect(t.takeException(), isNull);
    await _close(t, db);
  });

  testWidgets('revoked license shows Lisensi dicabut', (t) async {
    final db = await _seed(t);
    await _launch(t, db, testLicense().copyWith(revoked: true));
    expect(find.text('Lisensi dicabut'), findsOneWidget);
    await _close(t, db);
  });

  testWidgets('missing license after setup shows Lisensi belum aktif', (
    t,
  ) async {
    final db = await _seed(t);
    await _launch(t, db, null);
    expect(find.text('Lisensi belum aktif'), findsOneWidget);
    await _close(t, db);
  });

  testWidgets('expired license still opens Riwayat and Laporan BEP', (t) async {
    final db = await _seed(t);
    final c = await _launch(t, db, _expired);
    await _go(t, c, '/riwayat');
    expect(find.text('Lisensi habis'), findsNothing);
    expect(
      find.widgetWithText(PageHeader, 'Riwayat & laporan'),
      findsOneWidget,
    );
    await _go(t, c, '/laporan-bep');
    expect(find.text('Ekspor Excel'), findsOneWidget);
    expect(find.text('Atur BEP'), findsNothing);
    expect(t.takeException(), isNull);
    await _close(t, db);
  });

  testWidgets('expired license hides Tambah biaya and edit/delete on '
      'Pengeluaran', (t) async {
    final db = await _seed(t);
    final c = await _launch(t, db, _expired);
    await _go(t, c, '/pengeluaran');
    expect(find.text('Susu UHT'), findsOneWidget);
    expect(find.text('Tambah biaya'), findsNothing);
    expect(find.byTooltip('Ubah'), findsNothing);
    expect(find.byTooltip('Hapus'), findsNothing);
    await tapAndSettle(t, find.text('Susu UHT'));
    expect(find.byType(Dialog), findsNothing);
    await _close(t, db);
  });

  testWidgets('expired license hides Simpan, Pulihkan dari cadangan, but shows '
      'Buat cadangan', (t) async {
    final db = await _seed(t);
    final c = await _launch(t, db, _expired);
    await _go(t, c, '/pengaturan');
    expect(find.text('Simpan'), findsNothing);
    expect(find.text('Data contoh'), findsNothing);
    await tapAndSettle(t, find.text('Data'));
    expect(find.text('Buat cadangan'), findsOneWidget);
    expect(find.text('Pulihkan dari cadangan'), findsNothing);
    expect(t.takeException(), isNull);
    await _close(t, db);
  });

  testWidgets('expired license cannot edit delivery or send a broadcast', (
    t,
  ) async {
    final db = await _seed(t);
    await t.runAsync(() async {
      final product = (await LocalCatalogRepository(
        db,
      ).watchProducts().first).single;
      await LocalTransactionRepository(db).checkout(
        Cart(
          orderType: deliveryOrderType,
          deliveryFee: 5000,
          deliveryCourier: 'GoSend',
          items: [
            CartItem(
              productId: product.id,
              name: product.name,
              price: product.price,
              stock: product.stock,
              qty: 1,
            ),
          ],
        ),
        PaymentMethod.cash,
        received: 50000,
      );
      await LocalWhatsappRepository(db).log(
        phone: '6281234567890',
        kind: WhatsappKind.receipt,
        message: 'halo',
      );
    });
    final c = await _launch(t, db, _expired);
    await _go(t, c, '/riwayat');
    await tapAndSettle(t, find.textContaining('INV-'));
    expect(find.text('Cetak ulang'), findsOneWidget);
    expect(find.text('Ubah kurir'), findsNothing);
    expect(find.text('Void'), findsNothing);

    await _go(t, c, '/whatsapp');
    await tapAndSettle(t, find.text('Kirim pesan'));
    await tapAndSettle(t, find.text('Pilih semua'));
    expect(find.textContaining('Mulai kirim'), findsNothing);
    await _close(t, db);
  });

  testWidgets('entering a valid new key unlocks Kasir', (t) async {
    final db = await _seed(t);
    await _launch(t, db, _expired);
    await t.enterText(
      find.widgetWithText(TextField, 'License key'),
      'POS1.a.b',
    );
    await t.pump();
    await tapAndSettle(t, find.text('Verifikasi'));
    expect(find.text('Lisensi habis'), findsNothing);
    expect(find.widgetWithText(ProductTile, 'Kopi Susu'), findsOneWidget);
    expect(find.text('Bayar'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _close(t, db);
  });

  testWidgets('locks at midnight WIB while the app stays open', (t) async {
    final db = await _seed(t);
    // 23.59 WIB, 22 Mar 2027; expiresAt = 23 Mar.
    var now = DateTime.utc(2027, 3, 22, 16, 59);
    final c = await _launch(
      t,
      db,
      testLicense().copyWith(expiresAt: '2027-03-23'),
      clock: () => now,
    );
    expect(c.read(licenseStatusProvider), LicenseStatus.active);
    await _go(t, c, '/pengeluaran');
    await tapAndSettle(t, find.text('Tambah biaya'));
    expect(find.byType(PosFormPage), findsOneWidget);

    now = DateTime.utc(2027, 3, 22, 17, 0, 5);
    await t.pump(const Duration(minutes: 2));
    await settle(t);
    expect(c.read(licenseStatusProvider), LicenseStatus.expired);
    // Form yang terbuka ditutup, tidak bisa lagi menyimpan.
    expect(find.byType(PosFormPage), findsNothing);
    expect(find.text('Tambah biaya'), findsNothing);
    expect(t.takeException(), isNull);
    await _close(t, db);
  });

  for (final (pay, dialog) in [
    ('Rp20.000', 'Pembayaran berhasil'),
    ('QRIS', 'Sudah dibayar?'),
  ]) {
    testWidgets('locking while $dialog is open closes both cleanly', (t) async {
      final db = await _seed(t);
      var now = DateTime.utc(2027, 3, 22, 16, 59);
      await _launch(
        t,
        db,
        testLicense().copyWith(expiresAt: '2027-03-23'),
        clock: () => now,
      );
      await tapAndSettle(t, find.widgetWithText(ProductTile, 'Kopi Susu'));
      await tapAndSettle(t, find.text('Bayar Rp18.000'));
      await tapAndSettle(t, find.text(pay));
      await tapAndSettle(t, find.text('Konfirmasi pembayaran'));
      expect(find.text(dialog), findsOneWidget);

      now = DateTime.utc(2027, 3, 22, 17, 0, 5);
      await t.pump(const Duration(minutes: 2));
      await settle(t);
      expect(find.byType(PaymentPage), findsNothing);
      expect(find.text('Lisensi habis'), findsOneWidget);
      expect(t.takeException(), isNull);
      await _close(t, db);
    });
  }

  testWidgets('locking during a button loading dialog keeps the app usable', (
    t,
  ) async {
    final db = await _seed(t);
    var now = DateTime.utc(2027, 3, 22, 16, 59);
    final c = await _launch(
      t,
      db,
      testLicense().copyWith(expiresAt: '2027-03-23'),
      clock: () => now,
    );
    await tapAndSettle(t, find.widgetWithText(ProductTile, 'Kopi Susu'));
    await tapAndSettle(t, find.text('Bayar Rp18.000'));
    await tapAndSettle(t, find.text('Rp20.000'));
    await t.tap(find.text('Konfirmasi pembayaran'));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('Memproses…'), findsOneWidget);

    now = DateTime.utc(2027, 3, 22, 17, 0, 5);
    c.invalidate(licenseStatusProvider);
    await t.pump();
    await settle(t);
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.byType(PaymentPage), findsNothing);
    expect(find.text('Memproses…'), findsNothing);
    expect(find.text('Lisensi habis'), findsOneWidget);
    final sales = await t.runAsync(
      () => LocalTransactionRepository(db).watchByDate(DateTime.now()).first,
    );
    expect(sales, isEmpty);
    await _close(t, db);
  });

  testWidgets('lock screen fits a phone', (t) async {
    final db = await _seed(t);
    await _launch(t, db, _expired);
    t.view.physicalSize = const Size(360, 640);
    await settle(t);
    expect(find.text('Lisensi habis'), findsOneWidget);
    expect(t.takeException(), isNull);
    await _close(t, db);
  });

  testWidgets('recomputes the status when the app is resumed', (t) async {
    final db = await _seed(t);
    var now = DateTime.utc(2027, 3, 1);
    final c = await _launch(
      t,
      db,
      testLicense().copyWith(expiresAt: '2027-03-23'),
      clock: () => now,
    );
    expect(find.text('Lisensi habis'), findsNothing);

    now = DateTime.utc(2027, 4, 1);
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await settle(t);
    expect(c.read(licenseStatusProvider), LicenseStatus.expired);
    expect(find.text('Lisensi habis'), findsOneWidget);
    await _close(t, db);
  });
}
