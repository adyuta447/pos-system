import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_kasir/app/demo_seed.dart';
import 'package:pos_kasir/features/laporan/bep_export.dart';
import 'package:pos_data/pos_data.dart';

void main() {
  test('skema sewa all-in: tanpa belanja gas dan tagihan PLN', () async {
    final db = PosDatabase(NativeDatabase.memory());
    final today = DateTime(2026, 11, 29);
    await seedDemoMonth(db, today: today, scheme: DemoScheme.sewaTermasuk);
    final r = await LocalBepRepository(db).monthReport(DateTime(2026, 11));
    expect(r.missingHpp, isEmpty);
    expect(r.bep.bepRupiah, isNotNull);
    final n = await db
        .customSelect(
          "SELECT COUNT(*) n FROM expenses WHERE item = 'Gas 5kg' OR is_pln_bill = 1",
        )
        .getSingle();
    expect(n.read<int>('n'), 0);
    final inRent = await db
        .customSelect(
          'SELECT COUNT(*) n FROM consumables WHERE included_in_rent = 1',
        )
        .getSingle();
    expect(inRent.read<int>('n'), 2);
    // ignore: avoid_print
    print(
      'all-in fixed=${r.fixedCost} bep=${r.bep.bepRupiah} profit=${r.profit}',
    );
    await db.close();
  });

  test('data contoh sebulan menghasilkan laporan BEP lengkap', () async {
    final db = PosDatabase(NativeDatabase.memory());
    final n = await seedDemoMonth(db, today: DateTime(2026, 11, 29));
    final r = await LocalBepRepository(db).monthReport(DateTime(2026, 11));
    expect(n, greaterThan(500));
    expect(r.missingHpp, isEmpty);
    expect(r.fixedCost, greaterThan(0));
    expect(r.bep.bepRupiah, isNotNull);
    // ignore: avoid_print
    print(
      'trx=$n fixed=${r.fixedCost} bep=${r.bep.bepRupiah} profit=${r.profit}',
    );
    // Tanggal benar-benar tersebar sebulan, pengeluaran ikut tersimpan, seed ulang ditolak.
    final days = await db
        .customSelect(
          'SELECT COUNT(DISTINCT business_date) n FROM transactions',
        )
        .getSingle();
    expect(days.read<int>('n'), 28);
    final exp = await db
        .customSelect('SELECT COUNT(*) n FROM expenses')
        .getSingle();
    expect(exp.read<int>('n'), greaterThan(30));
    final spendDays = await db
        .customSelect('SELECT COUNT(DISTINCT business_date) n FROM expenses')
        .getSingle();
    expect(
      spendDays.read<int>('n'),
      28,
      reason: 'pengeluaran tersebar tiap hari',
    );
    final out = Platform.environment['DEMO_XLSX_OUT'];
    if (out != null) {
      File(out).writeAsBytesSync(buildBepXlsx(r, storeName: 'Warung Contoh'));
    }
    await expectLater(seedDemoMonth(db), throwsStateError);
    await db.close();
  });
}
