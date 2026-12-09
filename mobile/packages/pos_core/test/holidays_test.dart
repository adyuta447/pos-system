import 'package:pos_core/pos_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'hanya libur nasional dan cuti bersama, terurut, baris lipatan disambung',
    () {
      const ics =
          'BEGIN:VCALENDAR\r\n'
          'BEGIN:VEVENT\r\nDTSTART;VALUE=DATE:20261225\r\nSUMMARY:Hari Raya Natal\r\n'
          'DESCRIPTION:Hari libur nasional\r\nEND:VEVENT\r\n'
          'BEGIN:VEVENT\r\nDTSTART;VALUE=DATE:20261231\r\nSUMMARY:Malam Tahun Baru\r\n'
          'DESCRIPTION:Perayaan\\nUntuk menyembunyikan\r\nEND:VEVENT\r\n'
          'BEGIN:VEVENT\r\nDTSTART;VALUE=DATE:20260320\r\n'
          'SUMMARY:Cuti Bersama Idul\r\n  Fitri\r\n'
          'DESCRIPTION:Hari libur nasional\\nlainnya\r\nEND:VEVENT\r\n'
          'END:VCALENDAR\r\n';
      final h = parseHolidayIcs(ics);
      expect(h.map((x) => x.date), [
        DateTime(2026, 3, 20),
        DateTime(2026, 12, 25),
      ]);
      expect(h.first.name, 'Cuti Bersama Idul Fitri');
      expect(parseHolidayIcs(''), isEmpty);
    },
  );
}
