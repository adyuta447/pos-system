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

  testWidgets('ganti tema: halaman yang sudah dibuka ikut berubah warnanya', (
    t,
  ) async {
    t.view.physicalSize = const Size(1173, 768);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = PosDatabase(NativeDatabase.memory());
    final repo = LocalSettingsRepository(db);
    late StoreSettings base;
    await t.runAsync(() async {
      base = const StoreSettings(
        setupDone: true,
        storeName: 'Kopi Laris',
        userName: 'Rina',
      );
      await repo.save(base);
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const KasirApp(splashMinimum: Duration.zero),
      ),
    );
    await _settle(t);
    await t.tap(find.text('WhatsApp').first);
    await _settle(t);

    Color? titleColor() =>
        t.widget<Text>(find.text('Belum ada pesan')).style?.color;
    expect(titleColor(), const Color(0xFF09251C)); // Hangat: hijau tua

    await t.runAsync(() => repo.save(base.copyWith(colorScheme: 'dark')));
    await _settle(t);
    expect(titleColor(), const Color(0xFFF5F5F5)); // Gelap: putih netral

    await t.runAsync(() => repo.save(base.copyWith(colorScheme: 'light')));
    await _settle(t);
    expect(titleColor(), const Color(0xFF111111)); // Terang: hitam netral
    expect(PosColors.scheme, PosScheme.light);

    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  });
}
