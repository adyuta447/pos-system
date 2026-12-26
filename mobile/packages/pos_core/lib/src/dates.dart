import 'models.dart';

/// Rentang tanggal inklusif.
typedef DateSpan = ({DateTime from, DateTime to});

/// Tanggal tanpa jam.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Hari terakhir bulan dari [d].
DateTime endOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);

// shortcut: nama bulan Indonesia saja, tambahkan bila aplikasi perlu bahasa lain.
const shortMonthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Tanggal merah yang selalu sama tiap tahun. Lebaran, Nyepi, dst. ditetapkan pemerintah per
/// tahun, jadi pemilik yang menambahkannya sendiri.
List<DateTime> fixedHolidays(int year) => [
  DateTime(year, 1, 1),
  DateTime(year, 5, 1),
  DateTime(year, 6, 1),
  DateTime(year, 8, 17),
  DateTime(year, 12, 25),
];

/// Hari buka antara [from] dan [to] (inklusif): 7 hari = semua hari, 6 = Minggu libur,
/// 5 = Sabtu dan Minggu libur. [closed] = tanggal libur tambahan; yang sudah hari libur mingguan
/// tidak dihitung dua kali.
int openDaysBetween(
  DateTime from,
  DateTime to, {
  int workDaysPerWeek = defaultWorkDaysPerWeek,
  Iterable<DateTime> closed = const [],
}) {
  final off = {for (final d in closed) dateOnly(d)};
  var n = 0;
  for (
    var d = dateOnly(from);
    !d.isAfter(to);
    d = DateTime(d.year, d.month, d.day + 1)
  ) {
    final weekly =
        (workDaysPerWeek <= 6 && d.weekday == DateTime.sunday) ||
        (workDaysPerWeek <= 5 && d.weekday == DateTime.saturday);
    if (!weekly && !off.contains(d)) n++;
  }
  return n;
}
