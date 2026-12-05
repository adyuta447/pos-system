/// Rentang tanggal inklusif.
typedef DateSpan = ({DateTime from, DateTime to});

/// Tanggal tanpa jam.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Hari terakhir bulan dari [d].
DateTime endOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);

// shortcut: nama bulan Indonesia saja, tambahkan bila aplikasi perlu bahasa lain.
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
