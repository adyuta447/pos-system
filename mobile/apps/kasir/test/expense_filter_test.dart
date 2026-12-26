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
import 'package:pos_kasir/main.dart';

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

  Future<void> close(WidgetTester t, PosDatabase db) async {
    await t.pumpWidget(const SizedBox());
    unawaited(db.close());
    await t.pump(const Duration(seconds: 1));
  }

  Future<(PosDatabase, LocalCatalogRepository)> boot(
    WidgetTester t,
    Future<void> Function(LocalCatalogRepository c) seed, {
    Future<void> Function(PosDatabase db)? seedDb,
  }) async {
    t.view.physicalSize = const Size(1173, 768);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = PosDatabase(NativeDatabase.memory());
    final catalog = LocalCatalogRepository(db);
    await t.runAsync(() async {
      await LocalSettingsRepository(db).save(
        const StoreSettings(
          setupDone: true,
          storeName: 'Warung',
          userName: 'Rina',
        ),
      );
      await seed(catalog);
      if (seedDb != null) await seedDb(db);
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const KasirApp(splashMinimum: Duration.zero),
      ),
    );
    await _settle(t);
    return (db, catalog);
  }

  Future<PosDatabase> bootBiaya(WidgetTester t) async {
    final (db, _) = await boot(
      t,
      (_) async {},
      seedDb: (db) async {
        final repo = LocalExpenseRepository(db);
        Future<void> add(
          String item,
          int amount,
          ExpensePaymentSource source,
          CostType type,
        ) => repo.save(
          category: 'Operasional',
          amount: amount,
          source: source,
          date: DateTime.now(),
          item: item,
          costType: type,
        );
        await add(
          'Sewa',
          2500000,
          ExpensePaymentSource.nonCash,
          CostType.fixed,
        );
        await add('Gas', 100000, ExpensePaymentSource.cash, CostType.variable);
        await add(
          'Susu',
          50000,
          ExpensePaymentSource.nonCash,
          CostType.variable,
        );
      },
    );
    await t.tap(find.text('Biaya').first);
    await _settle(t);
    return db;
  }

  Finder chip(String label) => find.widgetWithText(CategoryChip, label);
  Future<void> tapChip(WidgetTester t, String label) async {
    await t.tap(chip(label));
    await _settle(t);
  }

  testWidgets('filter jenis dan sumber menyaring tabel dan kartu', (t) async {
    final db = await bootBiaya(t);
    expect(find.text('Sewa'), findsOneWidget);
    expect(find.text('Gas'), findsOneWidget);
    await tapChip(t, 'Biaya Per Porsi');
    expect(find.text('Sewa'), findsNothing);
    expect(find.text('Gas'), findsOneWidget);
    expect(find.text('Susu'), findsOneWidget);
    await tapChip(t, 'Tunai (Laci)');
    expect(find.text('Susu'), findsNothing);
    expect(find.text('Gas'), findsOneWidget);
    // Kartu: Total biaya dan Tunai = Rp100.000, Non-tunai = Rp0.
    expect(find.text('Rp100.000'), findsWidgets);
    expect(find.text('Rp0'), findsOneWidget);
    await close(t, db);
  });

  testWidgets('hitungan chip mengikuti filter lain', (t) async {
    final db = await bootBiaya(t);
    int count(String label) => t.widget<CategoryChip>(chip(label)).count;
    expect(count('Biaya Per Porsi'), 2);
    await tapChip(t, 'Non-tunai');
    expect(count('Biaya Per Porsi'), 1);
    expect(count('Biaya Bulanan'), 1);
    await close(t, db);
  });

  testWidgets('kombinasi tanpa hasil: chip tetap ada dan bisa dipulihkan', (
    t,
  ) async {
    final db = await bootBiaya(t);
    await tapChip(t, 'Biaya Bulanan');
    await tapChip(t, 'Tunai (Laci)');
    expect(find.text('Tidak ada biaya yang cocok'), findsOneWidget);
    expect(chip('Biaya Bulanan'), findsOneWidget);
    // 'Semua' kedua = baris sumber kas.
    await t.tap(chip('Semua').last);
    await _settle(t);
    expect(find.text('Sewa'), findsOneWidget);
    await close(t, db);
  });

  Future<void> openPicker(WidgetTester t) async {
    await t.tap(find.text('Ganti tanggal'));
    await _settle(t);
  }

  testWidgets('ganti periode mereset filter', (t) async {
    final db = await bootBiaya(t);
    await tapChip(t, 'Biaya Per Porsi');
    expect(find.text('Sewa'), findsNothing);
    await openPicker(t);
    Finder inDialog(String text) => find.descendant(
      of: find.byType(PosFormDialog),
      matching: find.text(text),
    );
    await t.tap(inDialog('1'));
    await t.tap(inDialog('${DateTime.now().day}'));
    await t.pump();
    await t.tap(inDialog('Pilih'));
    await _settle(t);
    expect(find.text('Sewa'), findsOneWidget);
    expect(t.widget<CategoryChip>(chip('Biaya Per Porsi')).selected, isFalse);
    await close(t, db);
  });

  testWidgets('batal pilih tanggal: filter tidak berubah', (t) async {
    final db = await bootBiaya(t);
    await tapChip(t, 'Biaya Per Porsi');
    await openPicker(t);
    await t.tap(
      find.descendant(
        of: find.byType(PosFormDialog),
        matching: find.text('Batal'),
      ),
    );
    await _settle(t);
    expect(find.text('Sewa'), findsNothing);
    expect(t.widget<CategoryChip>(chip('Biaya Per Porsi')).selected, isTrue);
    await close(t, db);
  });
}
