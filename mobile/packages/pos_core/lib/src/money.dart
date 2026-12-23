/// `Rp1.250.000`. Semua nominal uang adalah int rupiah.
String formatRupiah(int amount) {
  final digits = amount.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '${amount < 0 ? '-' : ''}Rp$digits';
}

/// Bagi [discount] ke tiap baris sebanding nilainya, supaya penjualan per produk ikut berkurang.
/// Jumlah hasilnya selalu tepat total baris dikurangi [discount] (tidak ada selisih pembulatan).
List<int> spreadDiscount(List<int> lines, int discount) {
  final total = lines.fold(0, (s, l) => s + l);
  if (discount <= 0 || total == 0) return lines;
  final net = <int>[];
  var seen = 0;
  var cut = 0;
  for (final line in lines) {
    seen += line;
    final next = discount * seen ~/ total;
    net.add(line - (next - cut));
    cut = next;
  }
  return net;
}

int calculateChange({required int received, required int total}) =>
    received - total;

/// PRD: tombol Uang Pas, 20rb, 50rb, 100rb. `null` = uang pas.
const quickCashAmounts = <int?>[null, 20000, 50000, 100000];
