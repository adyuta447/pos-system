class PublicHoliday {
  const PublicHoliday(this.date, this.name);
  final DateTime date;
  final String name;
}

/// Libur nasional dan cuti bersama dari kalender iCal Google "Hari Libur di Indonesia".
/// Entri berketerangan lain (mis. "Perayaan": 1 Ramadan, Malam Tahun Baru) bukan tanggal merah
/// dan dilewati. Hasil terurut menurut tanggal.
List<PublicHoliday> parseHolidayIcs(String ics) {
  final text = ics.replaceAll('\r\n', '\n').replaceAll('\n ', '');
  final out = <PublicHoliday>[];
  for (final m in RegExp(
    r'BEGIN:VEVENT(.*?)END:VEVENT',
    dotAll: true,
  ).allMatches(text)) {
    final e = m.group(1)!;
    final d = RegExp(r'DTSTART;VALUE=DATE:(\d{4})(\d\d)(\d\d)').firstMatch(e);
    final name = RegExp(r'SUMMARY:(.*)').firstMatch(e)?.group(1)?.trim();
    final kind = RegExp(r'DESCRIPTION:(.*)').firstMatch(e)?.group(1) ?? '';
    if (d == null || name == null || !kind.startsWith('Hari libur nasional')) {
      continue;
    }
    out.add(
      PublicHoliday(
        DateTime(int.parse(d[1]!), int.parse(d[2]!), int.parse(d[3]!)),
        name.replaceAll(r'\,', ','),
      ),
    );
  }
  return out..sort((a, b) => a.date.compareTo(b.date));
}
