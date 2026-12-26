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
import 'package:pos_ui/pos_ui.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/app/whatsapp_sender.dart';
import 'package:pos_kasir/main.dart';

import 'helpers.dart';

/// Toko siap pakai dengan dua pesan WhatsApp yang pernah dikirim (struk ke dua pelanggan).
Future<PosDatabase> _seeded() async {
  final db = PosDatabase(NativeDatabase.memory());
  await LocalSettingsRepository(db).save(
    const StoreSettings(
      setupDone: true,
      storeName: 'Kopi Laris',
      userName: 'Rina Novita',
    ),
  );
  final wa = LocalWhatsappRepository(db);
  await wa.log(
    phone: '6281111111111',
    kind: WhatsappKind.receipt,
    message: 'Struk lama',
    receiptNo: 'INV-LAMA-0001',
  );
  await wa.log(
    phone: '6282222222222',
    kind: WhatsappKind.receipt,
    message: 'Struk kedua',
  );
  return db;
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

/// Pengganti WhatsApp: mencatat nomor yang dibuka, tanpa membuka app lain.
class _FakeSender extends WhatsappSender {
  _FakeSender(super.ref);
  final opened = <String>[];
  final images = <String?>[];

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
    opened.add(phone);
    images.add(imagePath);
    return true;
  }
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

  testWidgets(
    'WhatsApp page lists sent receipts and broadcasts to every number',
    (t) async {
      t.view.physicalSize = const Size(1280, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final db = await t.runAsync(_seeded);
      late _FakeSender sender;
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db!),
            whatsappSenderProvider.overrideWith(
              (ref) => sender = _FakeSender(ref),
            ),
          ],
          child: const KasirApp(splashMinimum: Duration.zero),
        ),
      );
      await _settle(t);

      await openTool(t, 'WhatsApp');
      expect(find.text('INV-LAMA-0001'), findsOneWidget);
      expect(find.text('0811-1111-1111'), findsOneWidget);
      expect(find.text('Kirim ulang'), findsNWidgets(2));

      await _tap(t, find.text('Kirim pesan'));
      // Panel pesan baru muncul setelah ada pelanggan dipilih, dan bisa ditutup.
      expect(find.textContaining('Mulai kirim'), findsNothing);
      await _tap(t, find.text('Pilih semua'));
      expect(find.text('Mulai kirim (2)'), findsOneWidget);
      await _tap(t, find.byTooltip('Tutup'));
      expect(find.textContaining('Mulai kirim'), findsNothing);
      await _tap(t, find.text('Pilih semua'));
      await t.enterText(find.byType(TextField), 'Promo beli 2 gratis 1');
      await _settle(t);
      await _tap(t, find.text('Mulai kirim (2)'));
      expect(find.text('Kirim ke 2 pelanggan'), findsOneWidget);

      // Satu tap: chat pertama dibuka.
      await _tap(t, find.text('Kirim ke semua'));
      expect(sender.opened, ['6282222222222']);
      expect(find.textContaining('Tekan Kirim di WhatsApp'), findsOneWidget);

      // Kasir kembali dari WhatsApp: chat berikutnya terbuka sendiri setelah hitung mundur.
      Future<void> backFromWhatsapp() async {
        for (final state in const [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          t.binding.handleAppLifecycleStateChanged(state);
        }
        await t.pump();
      }

      await backFromWhatsapp();
      expect(
        find.textContaining('Membuka chat berikutnya dalam 3 detik'),
        findsOneWidget,
      );
      for (var i = 0; i < 3; i++) {
        await t.pump(const Duration(seconds: 1));
      }
      await _settle(t);
      expect(sender.opened, ['6282222222222', '6281111111111']);

      await backFromWhatsapp();
      expect(find.text('Pesan selesai'), findsOneWidget);
      expect(find.textContaining('2 dari 2 chat dibuka'), findsOneWidget);
      await _tap(t, find.text('Tutup'));
      expect(t.takeException(), isNull);

      await t.pumpWidget(const SizedBox());
      unawaited(db.close());
      await t.pump(const Duration(seconds: 1));
    },
  );
}
