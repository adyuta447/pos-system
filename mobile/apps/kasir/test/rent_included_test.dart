import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_kasir/app/providers.dart';
import 'package:pos_kasir/main.dart';

import 'helpers.dart';

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await loadInter();
  });

  testWidgets('centang termasuk sewa, lalu peringatan saat membelinya', (
    t,
  ) async {
    t.view.physicalSize = const Size(1173, 768);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = PosDatabase(NativeDatabase.memory());
    await t.runAsync(
      () =>
          LocalSettingsRepository(db)
              .save(const StoreSettings(setupDone: true, storeName: 'Warung')),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const KasirApp(splashMinimum: Duration.zero),
      ),
    );
    await settle(t);
    await tapAndSettle(t, find.text('Bahan').first);
    await tapAndSettle(t, find.text('Tambah'));
    await tapAndSettle(t, find.text('Bahan habis pakai').last);
    await t.enterText(find.widgetWithText(TextFormField, 'Nama'), 'Gas');
    await t.enterText(
      find.widgetWithText(TextFormField, 'Harga beli per unit'),
      '22000',
    );
    await t.enterText(
      find.widgetWithText(
        TextFormField,
        '1 unit cukup untuk kira-kira berapa porsi?',
      ),
      '100',
    );
    await settle(t);
    await tapAndSettle(t, find.text('Sudah termasuk sewa'));
    expect(find.text('Jatah per bulan (opsional)'), findsOneWidget);
    await tapAndSettle(t, find.text('Simpan'));
    expect(find.text('Termasuk sewa'), findsWidgets);

    await tapAndSettle(t, find.text('Biaya').first);
    await tapAndSettle(t, find.text('Tambah biaya'));
    await tapAndSettle(t, find.text('Tidak ditautkan'));
    await tapAndSettle(t, find.text('Gas').last);
    expect(find.textContaining('sudah termasuk sewa'), findsOneWidget);
    await tapAndSettle(t, find.text('Simpan'));
    final saved = await t.runAsync(
      () => LocalExpenseRepository(db).watchByDate(DateTime.now()).first,
    );
    expect(saved!.single.costType, CostType.fixed);
    expect(saved.single.consumableId, isNotNull);
    expect(t.takeException(), isNull);

    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  });
}
