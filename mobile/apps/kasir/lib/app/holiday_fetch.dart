import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pos_core/pos_core.dart';

const _holidayCalendar =
    'https://calendar.google.com/calendar/ical/id.indonesian%23holiday%40group.v.calendar.google.com/public/basic.ics';

/// Tanggal merah dan cuti bersama nasional dari kalender publik Google. Tidak butuh login atau API key.
/// shortcut: aplikasi web tidak bisa memakainya (Google memblokir akses dari browser), tambah proxy bila perlu.
Future<List<PublicHoliday>> fetchPublicHolidays() async {
  final r = await http
      .get(Uri.parse(_holidayCalendar))
      .timeout(const Duration(seconds: 15));
  if (r.statusCode != 200) {
    throw Exception('Kalender libur tidak bisa dibuka (${r.statusCode})');
  }
  return parseHolidayIcs(utf8.decode(r.bodyBytes));
}
