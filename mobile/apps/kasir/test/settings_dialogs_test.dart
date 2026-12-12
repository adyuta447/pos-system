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
import 'package:pos_kasir/main.dart';
import 'package:pos_ui/pos_ui.dart';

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

  testWidgets('Pengaturan: simpan dan batalkan lewat dialog konfirmasi', (
    t,
  ) async {
    t.view.physicalSize = const Size(1173, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = PosDatabase(NativeDatabase.memory());
    await t.runAsync(() async {
      await LocalSettingsRepository(db).save(
        const StoreSettings(
          setupDone: true,
          storeName: 'Kopi Laris',
          userName: 'Rina',
        ),
      );
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const KasirApp(splashMinimum: Duration.zero),
      ),
    );
    await _settle(t);
    await _tap(t, find.byType(ProfileButton));

    Finder inDialog(String text) => find.descendant(
      of: find.byType(IllustratedDialog),
      matching: find.text(text),
    );

    // Ubah nama, lalu Batalkan: harus konfirmasi dulu, "Batal" tidak membuang perubahan.
    await t.enterText(
      find.widgetWithText(TextFormField, 'Nama pengguna'),
      'Budi',
    );
    await _settle(t);
    await _tap(t, find.text('Batalkan'));
    expect(find.text('Batalkan perubahan?'), findsOneWidget);
    await _tap(t, inDialog('Batal'));
    expect(find.text('Ada yang belum disimpan'), findsOneWidget);

    // Simpan: konfirmasi, lalu pemberitahuan berhasil, dan tersimpan di database.
    await _tap(t, find.text('Simpan'));
    expect(find.text('Simpan perubahan?'), findsOneWidget);
    await _tap(t, inDialog('Simpan'));
    expect(find.text('Pengaturan tersimpan'), findsOneWidget);
    await _tap(t, inDialog('OK'));
    final saved = await t.runAsync(() => LocalSettingsRepository(db).get());
    expect(saved!.userName, 'Budi');
    expect(t.takeException(), isNull);

    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  });
}
