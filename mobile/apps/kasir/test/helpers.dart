import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_ui/pos_ui.dart';

/// Metrik font asli, supaya cek overflow sama dengan di perangkat.
Future<void> loadInter() async {
  final inter = FontLoader('packages/pos_ui/Inter');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final bytes = File('../../packages/pos_ui/assets/fonts/Inter-$w.ttf')
        .readAsBytesSync();
    inter.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await inter.load();
}

Future<void> settle(WidgetTester t) async {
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

Future<void> tapAndSettle(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await settle(t);
}

/// Biaya, Bahan, BEP, Laporan, dan WhatsApp dibuka lewat halaman Tools.
const toolPages = {
  'Biaya',
  'Bahan',
  'Event Harga',
  'BEP',
  'Laporan',
  'WhatsApp',
};

/// Buka halaman [label] lewat kartunya di halaman Tools.
Future<void> openTool(WidgetTester t, String label) async {
  await tapAndSettle(t, find.text('Tools').first);
  await tapAndSettle(t, find.widgetWithText(MenuCard, label));
}
