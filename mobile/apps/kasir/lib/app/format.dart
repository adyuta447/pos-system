import 'package:flutter/services.dart';
import 'package:pos_core/pos_core.dart';

const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _months = [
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

/// "Sabtu, 21 Nov 2026"
String formatDate(DateTime d) =>
    '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';

/// "21 Nov 2026"
String formatShortDate(DateTime d) =>
    '${d.day} ${_months[d.month - 1]} ${d.year}';

/// "Minggu 22 Nov 2026 13:05" (riwayat stok dan kolom Diubah, ringkas).
String formatCompactDateTime(DateTime d) =>
    '${_days[d.weekday - 1]} ${formatShortDate(d)} ${formatTime(d)}';

/// "08:05"
String formatTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Memformat angka bulat menjadi string dengan pemisah ribuan `.` (misal `50000` -> `50.000`).
String formatThousands(int amount) => amount.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => '.',
);

/// Mengambil nilai integer dari teks berpemisah ribuan (mengabaikan karakter non-digit).
int? parseFormattedInt(String? text) {
  if (text == null) return null;
  final digits = text.replaceAll(RegExp(r'\D'), '');
  return digits.isEmpty ? null : int.tryParse(digits);
}

/// Angka desimal Indonesia saat diketik: "1500,7" -> "1.500,7". Titik di akhir dianggap koma.
/// shortcut: kursor selalu pindah ke akhir teks; cukup untuk field pendek seperti tarif.
class DecimalThousandsInputFormatter extends TextInputFormatter {
  DecimalThousandsInputFormatter({this.decimals = 2});
  final int decimals;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var raw = newValue.text;
    if (raw.endsWith('.') && !raw.contains(',')) {
      raw = '${raw.substring(0, raw.length - 1)},';
    }
    final m = RegExp(r'^(\d*)(?:,(\d*))?$').firstMatch(raw.replaceAll('.', ''));
    if (m == null ||
        (m[2]?.length ?? 0) > decimals ||
        (m[1]?.length ?? 0) > 9) {
      return oldValue;
    }
    final whole = m[1]!.isEmpty ? '' : formatThousands(int.parse(m[1]!));
    final text = m[2] == null
        ? whole
        : '${whole.isEmpty ? '0' : whole},${m[2]}';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Formatter input angka yang otomatis menyisipkan pemisah ribuan `.` saat diketik.
class ThousandsInputFormatter extends TextInputFormatter {
  ThousandsInputFormatter({this.maxDigits = 9});
  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rawDigits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (rawDigits.isEmpty) return const TextEditingValue();

    final digits = rawDigits.length > maxDigits
        ? rawDigits.substring(0, maxDigits)
        : rawDigits;
    final formatted = formatThousands(int.parse(digits));

    final cursorOffset = newValue.selection.end.clamp(0, newValue.text.length);
    final digitsBeforeCursor = newValue.text
        .substring(0, cursorOffset)
        .replaceAll(RegExp(r'\D'), '')
        .length;

    var newCursor = 0;
    var seenDigits = 0;
    while (newCursor < formatted.length && seenDigits < digitsBeforeCursor) {
      if (formatted[newCursor] != '.') seenDigits++;
      newCursor++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newCursor),
    );
  }
}

/// "November 2026"
String formatMonth(DateTime d) => '${monthNames[d.month - 1]} ${d.year}';

/// Basis poin ke persen Indonesia: 4472 -> "44,72%".
String formatBp(int bp) {
  final sign = bp < 0 ? '-' : '';
  final a = bp.abs();
  return '$sign${formatThousands(a ~/ 100)},${(a % 100).toString().padLeft(2, '0')}%';
}

/// Sen ke rupiah dengan 2 desimal: 144470 -> "1.444,70".
String formatSen(int sen) =>
    '${formatThousands(sen ~/ 100)},${(sen % 100).toString().padLeft(2, '0')}';

/// "1.444,70" / "1444,7" / "1444" -> sen. Null bila tidak valid (maks 2 desimal).
int? parseSen(String input) {
  final m = RegExp(r'^(\d{1,3}(?:\.\d{3})*|\d+)(?:,(\d{1,2}))?$')
      .firstMatch(input.trim());
  if (m == null) return null;
  final rupiah = int.parse(m.group(1)!.replaceAll('.', ''));
  final frac = (m.group(2) ?? '').padRight(2, '0');
  return rupiah * 100 + int.parse(frac);
}

/// Takaran bahan baku tersimpan × 1000 ke teks: 500 -> "0,5", 200000 -> "200".
String formatAmount(int milli) {
  final frac = (milli % 1000)
      .toString()
      .padLeft(3, '0')
      .replaceAll(RegExp(r'0+$'), '');
  return frac.isEmpty ? '${milli ~/ 1000}' : '${milli ~/ 1000},$frac';
}

/// "0,5" / "1.5" / "200" -> takaran × 1000. Null bila bukan angka (maks 3 desimal).
int? parseAmount(String? input) {
  final m = RegExp(r'^(\d{1,6})(?:[.,](\d{1,3}))?$')
      .firstMatch(input?.trim() ?? '');
  if (m == null) return null;
  return int.parse(m[1]!) * 1000 + int.parse((m[2] ?? '').padRight(3, '0'));
}
