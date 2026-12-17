// Hitungan HPP dan BEP (Break Even Point). Semua uang int rupiah, persen dalam basis poin.
// Pembulatan "half up": ke rupiah/bp terdekat, .5 ke atas; hasil yang bisa minus dibulatkan
// menjauhi nol. Pembagian dihitung dari pecahan eksak (BigInt) lalu dibulatkan SEKALI.

/// Jenis biaya: Biaya Variabel (dihitung per porsi) atau Biaya Tetap (overhead).
enum CostType {
  variable('Biaya Per Porsi'),
  fixed('Biaya Bulanan');

  const CostType(this.label);
  final String label;

  /// Nilai di database: 'variable' | 'fixed'. Nilai tidak dikenal dianggap biaya tetap.
  static CostType fromDb(String? v) =>
      values.firstWhere((t) => t.name == v, orElse: () => CostType.fixed);
}

/// Bagi n / d, bulatkan ke terdekat; .5 menjauhi nol. d harus > 0.
int _divRound(BigInt n, BigInt d) {
  final neg = n.isNegative;
  final a = n.abs();
  final q = (a * BigInt.two + d) ~/ (d * BigInt.two);
  return (neg ? -q : q).toInt();
}

/// ceil(n / d) untuk n >= 0, d > 0.
int _divCeil(BigInt n, BigInt d) => ((n + d - BigInt.one) ~/ d).toInt();

BigInt _b(int v) => BigInt.from(v);

void _nonNegative(int v, String name) {
  if (v < 0) throw ArgumentError.value(v, name, 'tidak boleh minus');
}

void _positive(int v, String name) {
  if (v <= 0) throw ArgumentError.value(v, name, 'harus lebih dari 0');
}

/// Gas/minyak: harga per porsi = purchasePrice * weight / portionsPerUnit, half up.
/// [weight] = bobot pemakaian produk ini (default 1; mis. 2 = goreng dua kali lebih lama).
int yieldCostPerPortion({
  required int purchasePrice,
  required int portionsPerUnit,
  int weight = 1,
}) {
  _nonNegative(purchasePrice, 'purchasePrice');
  _positive(portionsPerUnit, 'portionsPerUnit');
  if (weight < 1) throw ArgumentError.value(weight, 'weight', 'minimal 1');
  return _divRound(_b(purchasePrice) * _b(weight), _b(portionsPerUnit));
}

/// Helper "berapa kali masak × berapa porsi per masak" = porsi per unit (tabung, jerigen).
int portionsPerUnit({required int usesPerUnit, required int portionsPerUse}) {
  _positive(usesPerUnit, 'usesPerUnit');
  _positive(portionsPerUse, 'portionsPerUse');
  return usesPerUnit * portionsPerUse;
}

BigInt _wattMinutes(int watt, int cookMinutes, int warmWatt, int warmMinutes) {
  _nonNegative(watt, 'watt');
  _nonNegative(cookMinutes, 'cookMinutes');
  _nonNegative(warmWatt, 'warmWatt');
  _nonNegative(warmMinutes, 'warmMinutes');
  return _b(watt) * _b(cookMinutes) + _b(warmWatt) * _b(warmMinutes);
}

/// Pembagi watt-menit × sen/kWh ke rupiah: 60 menit × 1000 W × 100 sen.
final _wattMinuteSen = BigInt.from(60 * 1000 * 100);

/// Biaya listrik alat per sekali masak (rupiah, half up). Tarif dalam sen per kWh:
/// Rp1.444,70/kWh = 144470.
int applianceCostPerCook({
  required int watt,
  required int cookMinutes,
  int warmWatt = 0,
  int warmMinutes = 0,
  required int tariffSenPerKwh,
}) {
  _nonNegative(tariffSenPerKwh, 'tariffSenPerKwh');
  final wm = _wattMinutes(watt, cookMinutes, warmWatt, warmMinutes);
  return _divRound(wm * _b(tariffSenPerKwh), _wattMinuteSen);
}

/// Biaya listrik alat per porsi, dibulatkan sekali dari pecahan eksak (bukan dari per masak).
int applianceCostPerPortion({
  required int watt,
  required int cookMinutes,
  int warmWatt = 0,
  int warmMinutes = 0,
  required int tariffSenPerKwh,
  required int portionsPerCook,
}) {
  _nonNegative(tariffSenPerKwh, 'tariffSenPerKwh');
  _positive(portionsPerCook, 'portionsPerCook');
  final wm = _wattMinutes(watt, cookMinutes, warmWatt, warmMinutes);
  return _divRound(
    wm * _b(tariffSenPerKwh),
    _wattMinuteSen * _b(portionsPerCook),
  );
}

/// Sisa tagihan PLN yang masuk Biaya Tetap (kulkas, lampu). Minimal 0.
int fixedElectricity({
  required int monthlyBill,
  required int variableElectricityUsed,
}) {
  final rest = monthlyBill - variableElectricityUsed;
  return rest < 0 ? 0 : rest;
}

/// BEP unit per produk: ceil(fixedCost / (price - variableCostPerUnit)).
/// Null bila harga <= biaya variabel (tidak akan pernah balik modal).
int? bepUnits({
  required int fixedCost,
  required int price,
  required int variableCostPerUnit,
}) {
  _nonNegative(fixedCost, 'fixedCost');
  final margin = price - variableCostPerUnit;
  if (margin <= 0) return null;
  return _divCeil(_b(fixedCost), _b(margin));
}

/// Nilai bulanan dibagi hari buka, dibulatkan ke atas: ceil(value / daysOpen).
int perDay(int monthlyValue, int daysOpen) {
  _positive(daysOpen, 'daysOpen');
  _nonNegative(monthlyValue, 'monthlyValue');
  return _divCeil(_b(monthlyValue), _b(daysOpen));
}

/// Penjualan per hari yang masih dibutuhkan untuk mencapai BEP: ceil((BEP - penjualan sejauh ini) / sisa
/// hari buka). 0 bila BEP sudah tercapai; null bila BEP tidak bisa dihitung atau tidak ada hari tersisa.
int? remainingDailyTarget({
  required int? bepRupiah,
  required int salesSoFar,
  required int remainingOpenDays,
}) {
  if (bepRupiah == null) return null;
  final gap = bepRupiah - salesSoFar;
  if (gap <= 0) return 0;
  return remainingOpenDays <= 0 ? null : perDay(gap, remainingOpenDays);
}

/// Hasil BEP multi-produk (sales mix) untuk satu periode.
class BepResult {
  const BepResult({
    required this.contributionMargin,
    required this.contributionRatioBp,
    required this.bepRupiah,
    required this.profit,
    required this.marginOfSafetyBp,
  });

  /// Margin kontribusi = penjualan - biaya variabel (bisa minus).
  final int contributionMargin;

  /// Rasio margin kontribusi (bp). Null bila penjualan 0.
  final int? contributionRatioBp;

  /// Penjualan minimal supaya balik modal. Null bila margin kontribusi <= 0.
  final int? bepRupiah;

  /// Laba = margin kontribusi - biaya tetap (bisa minus).
  final int profit;

  /// Margin keamanan (bp) = (penjualan - BEP) / penjualan. Null bila margin kontribusi <= 0.
  final int? marginOfSafetyBp;

  @override
  bool operator ==(Object other) =>
      other is BepResult &&
      other.contributionMargin == contributionMargin &&
      other.contributionRatioBp == contributionRatioBp &&
      other.bepRupiah == bepRupiah &&
      other.profit == profit &&
      other.marginOfSafetyBp == marginOfSafetyBp;

  @override
  int get hashCode => Object.hash(
    contributionMargin,
    contributionRatioBp,
    bepRupiah,
    profit,
    marginOfSafetyBp,
  );

  @override
  String toString() =>
      'BepResult(contributionMargin: $contributionMargin, contributionRatioBp: '
      '$contributionRatioBp, bepRupiah: $bepRupiah, profit: $profit, '
      'marginOfSafetyBp: $marginOfSafetyBp)';
}

/// BEP multi-produk: BEP (Rp) = FC / (1 - ΣVC/ΣPenjualan) = FC × penjualan / MK.
BepResult calculateBep({
  required int fixedCost,
  required int sales,
  required int variableCost,
}) {
  _nonNegative(fixedCost, 'fixedCost');
  _nonNegative(sales, 'sales');
  _nonNegative(variableCost, 'variableCost');
  final cm = sales - variableCost;
  final profit = cm - fixedCost;
  final positive = cm > 0;
  return BepResult(
    contributionMargin: cm,
    contributionRatioBp: sales == 0 ? null : ratioBp(cm, sales),
    bepRupiah: positive ? _divRound(_b(fixedCost) * _b(sales), _b(cm)) : null,
    profit: profit,
    marginOfSafetyBp: positive
        ? _divRound(_b(profit) * _b(10000), _b(cm))
        : null,
  );
}

/// Biaya aktual per porsi (gas/minyak) dalam satu periode. Null bila belum ada porsi terjual.
int? actualCostPerPortion({
  required int totalPurchased,
  required int weightedPortionsSold,
}) {
  _nonNegative(totalPurchased, 'totalPurchased');
  _nonNegative(weightedPortionsSold, 'weightedPortionsSold');
  if (weightedPortionsSold == 0) return null;
  return _divRound(_b(totalPurchased), _b(weightedPortionsSold));
}

/// Saran porsi per unit dari data nyata. Null bila belum ada pembelian.
int? suggestedPortionsPerUnit({
  required int unitsPurchased,
  required int weightedPortionsSold,
}) {
  _nonNegative(unitsPurchased, 'unitsPurchased');
  _nonNegative(weightedPortionsSold, 'weightedPortionsSold');
  if (unitsPurchased == 0) return null;
  return _divRound(_b(weightedPortionsSold), _b(unitsPurchased));
}

/// [part] ÷ [whole] dalam basis poin (bisa minus), dibulatkan sekali; 0 bila [whole] 0.
int ratioBp(int part, int whole) =>
    whole == 0 ? 0 : _divRound(_b(part) * _b(10000), _b(whole));
