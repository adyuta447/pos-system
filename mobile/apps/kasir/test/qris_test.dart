import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/app/whatsapp_sender.dart';
import 'package:pos_kasir/main.dart';
import 'package:pos_ui/pos_ui.dart';

import 'helpers.dart';

/// Pengganti WhatsApp: mencatat nomor, gambar, dan isi pesan yang dikirim.
class _FakeSender extends WhatsappSender {
  _FakeSender(super.ref);
  final sent = <(String, String?, String)>[];

  @override
  Future<bool> open(
    String phone,
    String message, {
    required WhatsappKind kind,
    String? transactionId,
    String? receiptNo,
    bool log = true,
    String? imagePath,
  }) async {
    sent.add((phone, imagePath, message));
    if (log) {
      await ref
          .read(whatsappRepositoryProvider)
          .log(
            phone: phone,
            kind: kind,
            message: message,
            transactionId: transactionId,
            receiptNo: receiptNo,
          );
    }
    return true;
  }
}

Future<void> _settle(WidgetTester t) async {
  // Tombol utama menunggu jeda singkat sebelum aksinya berjalan.
  await t.pump(posActionDelay);
  for (var i = 0; i < 5; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump();
  }
  await t.pump(const Duration(milliseconds: 600));
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await _settle(t);
}

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final inter = FontLoader('packages/pos_ui/Inter');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      final bytes = File('../../packages/pos_ui/assets/fonts/Inter-$w.ttf')
          .readAsBytesSync();
      inter.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await inter.load();
  });

  testWidgets('QRIS payment shows the store QR and sends it to the customer', (
    t,
  ) async {
    t.view.physicalSize = const Size(1173, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final dir = Directory.systemTemp.createTempSync('qris_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final image = File('${dir.path}/qris.png')
      ..writeAsBytesSync(const [0x89, 0x50]);

    final db = PosDatabase(NativeDatabase.memory());
    await t.runAsync(() async {
      await LocalSettingsRepository(db).save(
        StoreSettings(
          setupDone: true,
          storeName: 'Kopi Laris',
          userName: 'Rina',
          qrisImagePath: image.path,
        ),
      );
      final catalog = LocalCatalogRepository(db);
      final cat = await catalog.saveCategory(name: 'Kopi');
      await catalog.saveProduct(
        ProductView(
          id: '',
          name: 'Kopi Susu',
          price: 18000,
          categoryId: cat,
          stock: 5,
        ),
        isNew: true,
      );
    });
    late _FakeSender sender;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          whatsappSenderProvider.overrideWith(
            (ref) => sender = _FakeSender(ref),
          ),
        ],
        child: const KasirApp(splashMinimum: Duration.zero),
      ),
    );
    await _settle(t);

    await _tap(t, find.widgetWithText(ProductTile, 'Kopi Susu'));
    await _tap(t, find.text('Bayar Rp18.000'));
    // Tunai: tidak ada QR. QRIS: QR toko dan tombol kirim muncul.
    expect(find.text('Kirim QRIS ke pelanggan'), findsNothing);
    await _tap(
      t,
      find.descendant(
        of: find.byType(PosSegmented),
        matching: find.text('QRIS'),
      ),
    );
    expect(find.text('Kirim QRIS ke pelanggan'), findsOneWidget);
    await _tap(t, find.text('Kirim QRIS ke pelanggan'));
    // Dialog nomor pelanggan, lalu gambar QRIS ikut dikirim di chat WhatsApp.
    await t.enterText(find.byType(TextFormField), '0812 3456 7890');
    await _tap(t, find.text('Kirim'));
    expect(sender.sent.single.$1, '6281234567890');
    expect(sender.sent.single.$2, image.path);
    expect(sender.sent.single.$3, contains('Rp18.000'));
    expect(t.takeException(), isNull);

    // Konfirmasi lunas: invoice bisa dikirim dari riwayat WhatsApp, tanpa gambar QRIS.
    await _tap(t, find.text('Konfirmasi pembayaran'));
    await _tap(t, find.text('Sudah'));
    await _tap(t, find.text('Tutup')); // printer belum diatur
    expect(find.text('Kirim struk ke WhatsApp'), findsOneWidget);
    await _tap(t, find.text('Transaksi baru'));
    await openTool(t, 'WhatsApp');
    await _tap(t, find.text('Kirim invoice'));
    await _tap(t, find.text('Kirim'));
    expect(find.text('Kirim invoice'), findsNothing);
    expect(sender.sent.length, 2);
    expect(sender.sent.last.$1, '6281234567890');
    expect(sender.sent.last.$2, isNull);
    expect(sender.sent.last.$3, contains('Rp18.000'));
    expect(t.takeException(), isNull);

    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  });
}
