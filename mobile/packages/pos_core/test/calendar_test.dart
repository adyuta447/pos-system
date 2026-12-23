import 'package:pos_core/pos_core.dart';
import 'package:test/test.dart';

void main() {
  // Desember 2026: 31 hari, 4 Minggu (6, 13, 20, 27) dan 4 Sabtu (5, 12, 19, 26); 25 Des = Jumat.
  final from = DateTime(2026, 12);
  final to = DateTime(2026, 12, 31);

  test('hari buka per bulan menurut hari kerja per minggu', () {
    expect(openDaysBetween(from, to, workDaysPerWeek: 7), 31);
    expect(openDaysBetween(from, to), 27);
    expect(openDaysBetween(from, to, workDaysPerWeek: 5), 23);
  });

  test('libur tambahan: tidak dihitung dua kali di hari libur mingguan', () {
    final closed = [DateTime(2026, 12, 25, 9), DateTime(2026, 12, 6)];
    expect(openDaysBetween(from, to, closed: closed), 26);
    expect(openDaysBetween(from, to, workDaysPerWeek: 5, closed: closed), 22);
  });

  test('rentang satu hari dan rentang terbalik', () {
    expect(openDaysBetween(DateTime(2026, 12, 9), DateTime(2026, 12, 9)), 1);
    expect(openDaysBetween(DateTime(2026, 12, 6), DateTime(2026, 12, 6)), 0);
    expect(openDaysBetween(to, from), 0);
  });

  test('tanggal merah tetap', () {
    expect(fixedHolidays(2026), contains(DateTime(2026, 8, 17)));
    expect(fixedHolidays(2026), hasLength(5));
  });

  group('remainingDailyTarget', () {
    test('sisa BEP dibagi sisa hari buka, dibulatkan ke atas', () {
      expect(
        remainingDailyTarget(
          bepRupiah: 1367304,
          salesSoFar: 651000,
          remainingOpenDays: 19,
        ),
        37701,
      );
    });
    test('BEP tercapai = 0, tanpa BEP atau tanpa hari tersisa = null', () {
      expect(
        remainingDailyTarget(
          bepRupiah: 500,
          salesSoFar: 500,
          remainingOpenDays: 0,
        ),
        0,
      );
      expect(
        remainingDailyTarget(
          bepRupiah: null,
          salesSoFar: 1,
          remainingOpenDays: 5,
        ),
        isNull,
      );
      expect(
        remainingDailyTarget(
          bepRupiah: 900,
          salesSoFar: 1,
          remainingOpenDays: 0,
        ),
        isNull,
      );
    });
  });
}
