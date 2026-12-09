import 'package:drift/native.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';
import 'package:test/test.dart';

void main() {
  late PosDatabase db;
  setUp(() => db = PosDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test(
    'hari kerja dan libur tersimpan, dan jadi hari buka laporan BEP',
    () async {
      final repo = LocalSettingsRepository(db);
      expect((await repo.get()).workDaysPerWeek, 6);

      await repo.save(
        (await repo.get()).copyWith(
          workDaysPerWeek: 5,
          closedDates: [DateTime(2026, 12, 25, 10), DateTime(2026, 12, 25)],
        ),
      );
      final s = await repo.get();
      expect(s.workDaysPerWeek, 5);
      expect(s.closedDates, [DateTime(2026, 12, 25)]);

      final report = await LocalBepRepository(db)
          .monthReport(DateTime(2026, 12));
      expect(report.daysOpen, 22); // 23 hari Senin-Jumat, 25 Des libur
    },
  );

  test('hari kerja di luar 5-7 ditolak', () async {
    final repo = LocalSettingsRepository(db);
    for (final n in [4, 8]) {
      await expectLater(
        repo.save((await repo.get()).copyWith(workDaysPerWeek: n)),
        throwsArgumentError,
      );
    }
  });
}
