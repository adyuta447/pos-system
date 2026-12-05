// Unit test untuk kontrak BEP & HPP (pos_core/lib/src/bep.dart).
// Sumber kebenaran: BEP_SPEC.md (golden example Nasi Ayam Goreng + aturan pembulatan).
// Setiap angka harapan dihitung manual di komentar supaya reviewer bisa cek ulang.
//
// Pembulatan "half up" = ke rupiah/bp terdekat, .5 naik. Untuk hasil yang bisa
// negatif (marginOfSafetyBp) dibulatkan half away from zero.

import 'package:pos_core/pos_core.dart';
import 'package:test/test.dart';

void main() {
  test('CostType punya variable dan fixed', () {
    expect(CostType.values, [CostType.variable, CostType.fixed]);
  });

  group('yieldCostPerPortion (gas/minyak)', () {
    test('golden: minyak dan gas', () {
      // 36.000 / 150 = 240 tepat
      expect(
        yieldCostPerPortion(purchasePrice: 36000, portionsPerUnit: 150),
        240,
      );
      // 22.000 / 200 = 110 tepat
      expect(
        yieldCostPerPortion(purchasePrice: 22000, portionsPerUnit: 200),
        110,
      );
    });

    test('golden: gas dengan portionsPerUnit(5, 40)', () {
      final ppu = portionsPerUnit(
        usesPerUnit: 5,
        portionsPerUse: 40,
      ); // 5 × 40 = 200
      expect(ppu, 200);
      expect(
        yieldCostPerPortion(purchasePrice: 22000, portionsPerUnit: ppu),
        110,
      );
    });

    test('weight mengalikan harga sebelum dibagi', () {
      // 36.000 × 2 / 150 = 480
      expect(
        yieldCostPerPortion(
          purchasePrice: 36000,
          portionsPerUnit: 150,
          weight: 2,
        ),
        480,
      );
      // weight default = 1
      expect(
        yieldCostPerPortion(purchasePrice: 36000, portionsPerUnit: 150),
        yieldCostPerPortion(
          purchasePrice: 36000,
          portionsPerUnit: 150,
          weight: 1,
        ),
      );
    });

    test('half up: .5 naik, .49 turun', () {
      // 1 / 2 = 0,5 -> 1
      expect(yieldCostPerPortion(purchasePrice: 1, portionsPerUnit: 2), 1);
      // 3 / 2 = 1,5 -> 2
      expect(yieldCostPerPortion(purchasePrice: 3, portionsPerUnit: 2), 2);
      // 49 / 100 = 0,49 -> 0
      expect(yieldCostPerPortion(purchasePrice: 49, portionsPerUnit: 100), 0);
      // 149 / 100 = 1,49 -> 1
      expect(yieldCostPerPortion(purchasePrice: 149, portionsPerUnit: 100), 1);
      // 150 / 100 = 1,5 -> 2
      expect(yieldCostPerPortion(purchasePrice: 150, portionsPerUnit: 100), 2);
      // 151 / 100 = 1,51 -> 2
      expect(yieldCostPerPortion(purchasePrice: 151, portionsPerUnit: 100), 2);
    });

    test('dibulatkan sekali dari price × weight / portions', () {
      // 1 × 3 / 2 = 1,5 -> 2. (Kalau dibulatkan per porsi dulu: round(0,5)=1, × 3 = 3 -> salah.)
      expect(
        yieldCostPerPortion(purchasePrice: 1, portionsPerUnit: 2, weight: 3),
        2,
      );
    });

    test('harga 0 -> 0', () {
      expect(yieldCostPerPortion(purchasePrice: 0, portionsPerUnit: 150), 0);
    });

    test('portionsPerUnit <= 0 atau weight < 1 -> ArgumentError', () {
      expect(
        () => yieldCostPerPortion(purchasePrice: 36000, portionsPerUnit: 0),
        throwsArgumentError,
      );
      expect(
        () => yieldCostPerPortion(purchasePrice: 36000, portionsPerUnit: -1),
        throwsArgumentError,
      );
      expect(
        () => yieldCostPerPortion(
          purchasePrice: 36000,
          portionsPerUnit: 150,
          weight: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => yieldCostPerPortion(
          purchasePrice: 36000,
          portionsPerUnit: 150,
          weight: -2,
        ),
        throwsArgumentError,
      );
    });
  });

  group('portionsPerUnit', () {
    test('hasil kali usesPerUnit × portionsPerUse', () {
      expect(portionsPerUnit(usesPerUnit: 5, portionsPerUse: 40), 200);
      expect(portionsPerUnit(usesPerUnit: 1, portionsPerUse: 1), 1);
    });

    test('<= 0 -> ArgumentError', () {
      expect(
        () => portionsPerUnit(usesPerUnit: 0, portionsPerUse: 40),
        throwsArgumentError,
      );
      expect(
        () => portionsPerUnit(usesPerUnit: 5, portionsPerUse: 0),
        throwsArgumentError,
      );
      expect(
        () => portionsPerUnit(usesPerUnit: -5, portionsPerUse: 40),
        throwsArgumentError,
      );
      expect(
        () => portionsPerUnit(usesPerUnit: 5, portionsPerUse: -40),
        throwsArgumentError,
      );
    });
  });

  group('listrik alat (rice cooker)', () {
    // Golden: wattMinutes = 400 × 30 + 40 × 240 = 12.000 + 9.600 = 21.600
    // per masak  = 21.600 × 144.470 / 6.000.000   = 3.120.552.000 / 6.000.000   = 520,092  -> 520
    // per porsi  = 3.120.552.000 / (6.000.000 × 20) = 3.120.552.000 / 120.000.000 = 26,0046 -> 26
    test('golden: per masak 520', () {
      expect(
        applianceCostPerCook(
          watt: 400,
          cookMinutes: 30,
          warmWatt: 40,
          warmMinutes: 240,
          tariffSenPerKwh: 144470,
        ),
        520,
      );
    });

    test('golden: per porsi 26', () {
      expect(
        applianceCostPerPortion(
          watt: 400,
          cookMinutes: 30,
          warmWatt: 40,
          warmMinutes: 240,
          tariffSenPerKwh: 144470,
          portionsPerCook: 20,
        ),
        26,
      );
    });

    test('tanpa warm (default 0)', () {
      // 400 × 30 = 12.000; × 144.470 / 6.000.000 = 288,94 -> 289
      expect(
        applianceCostPerCook(
          watt: 400,
          cookMinutes: 30,
          tariffSenPerKwh: 144470,
        ),
        289,
      );
      // / 20 porsi = 14,447 -> 14
      expect(
        applianceCostPerPortion(
          watt: 400,
          cookMinutes: 30,
          tariffSenPerKwh: 144470,
          portionsPerCook: 20,
        ),
        14,
      );
    });

    test('half up per masak: .5 naik, .49 turun', () {
      // tarif 100.000 sen (Rp1.000/kWh). 30 W × 1 menit = 30; 30 × 100.000 / 6.000.000 = 0,5 -> 1
      expect(
        applianceCostPerCook(watt: 30, cookMinutes: 1, tariffSenPerKwh: 100000),
        1,
      );
      // 90 × 100.000 / 6.000.000 = 1,5 -> 2
      expect(
        applianceCostPerCook(watt: 90, cookMinutes: 1, tariffSenPerKwh: 100000),
        2,
      );
      // 49 W × 6 menit = 294; 294 × 100.000 / 6.000.000 = 4,9 -> 5 (kontrol)
      expect(
        applianceCostPerCook(watt: 49, cookMinutes: 6, tariffSenPerKwh: 100000),
        5,
      );
      // 89 × 100.000 / 6.000.000 = 1,4833 -> 1
      expect(
        applianceCostPerCook(watt: 89, cookMinutes: 1, tariffSenPerKwh: 100000),
        1,
      );
      // 2.694 W × 1 menit × 10.000 / 6.000.000 = 4,49 -> 4
      expect(
        applianceCostPerCook(
          watt: 2694,
          cookMinutes: 1,
          tariffSenPerKwh: 10000,
        ),
        4,
      );
    });

    test('half up per porsi: .5 naik', () {
      // 30 × 100.000 / (6.000.000 × 1) = 0,5 -> 1
      expect(
        applianceCostPerPortion(
          watt: 30,
          cookMinutes: 1,
          tariffSenPerKwh: 100000,
          portionsPerCook: 1,
        ),
        1,
      );
      // 60 × 100.000 / (6.000.000 × 4) = 0,25 -> 0
      expect(
        applianceCostPerPortion(
          watt: 60,
          cookMinutes: 1,
          tariffSenPerKwh: 100000,
          portionsPerCook: 4,
        ),
        0,
      );
    });

    test('per porsi dibulatkan SEKALI dari pecahan eksak (bukan dari per masak yang sudah dibulatkan)', () {
      // 96 W × 6 menit = 576; tarif 100.000
      // per masak eksak = 576 × 100.000 / 6.000.000 = 9,6 -> 10
      // per porsi eksak = 9,6 / 4 = 2,4 -> 2   (benar)
      // kalau dibulatkan per masak dulu: 10 / 4 = 2,5 -> 3   (salah)
      expect(
        applianceCostPerCook(watt: 96, cookMinutes: 6, tariffSenPerKwh: 100000),
        10,
      );
      expect(
        applianceCostPerPortion(
          watt: 96,
          cookMinutes: 6,
          tariffSenPerKwh: 100000,
          portionsPerCook: 4,
        ),
        2,
      );
    });

    test('portionsPerCook <= 0 -> ArgumentError', () {
      expect(
        () => applianceCostPerPortion(
          watt: 400,
          cookMinutes: 30,
          tariffSenPerKwh: 144470,
          portionsPerCook: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => applianceCostPerPortion(
          watt: 400,
          cookMinutes: 30,
          tariffSenPerKwh: 144470,
          portionsPerCook: -1,
        ),
        throwsArgumentError,
      );
    });
  });

  group('golden HPP Nasi Ayam Goreng', () {
    test('jumlah komponen = 11.056, MK = 8.944, rasio = 4472 bp', () {
      const ayam = 7000;
      const nasi = 120 * 14000 ~/ 1000; // 120 g × Rp14.000/kg = 1.680
      const bumbu = 800;
      const kemasan = 1200;
      final minyak = yieldCostPerPortion(
        purchasePrice: 36000,
        portionsPerUnit: 150,
      ); // 240
      final gas = yieldCostPerPortion(
        purchasePrice: 22000,
        portionsPerUnit: portionsPerUnit(usesPerUnit: 5, portionsPerUse: 40),
      ); // 110
      final listrik = applianceCostPerPortion(
        watt: 400,
        cookMinutes: 30,
        warmWatt: 40,
        warmMinutes: 240,
        tariffSenPerKwh: 144470,
        portionsPerCook: 20,
      ); // 26
      expect(nasi, 1680);
      expect(minyak, 240);
      expect(gas, 110);
      expect(listrik, 26);

      // 7.000 + 1.680 + 800 + 1.200 + 240 + 110 + 26 = 11.056
      final hpp = ayam + nasi + bumbu + kemasan + minyak + gas + listrik;
      expect(hpp, 11056);

      // MK/unit = 20.000 − 11.056 = 8.944 ; rasio = 8.944 / 20.000 = 0,4472 -> 4472 bp
      const price = 20000;
      expect(price - hpp, 8944);
      final perUnit = calculateBep(
        fixedCost: 0,
        sales: price,
        variableCost: hpp,
      );
      expect(perUnit.contributionMargin, 8944);
      expect(perUnit.contributionRatioBp, 4472);
    });
  });

  group('fixedElectricity', () {
    test('golden: sisa tagihan PLN', () {
      // 500.000 − 150.000 = 350.000
      expect(
        fixedElectricity(monthlyBill: 500000, variableElectricityUsed: 150000),
        350000,
      );
    });

    test('golden: di-clamp ke 0', () {
      // 100.000 − 150.000 = −50.000 -> 0
      expect(
        fixedElectricity(monthlyBill: 100000, variableElectricityUsed: 150000),
        0,
      );
    });

    test('sama besar -> 0, tanpa pemakaian variabel -> seluruh tagihan', () {
      expect(
        fixedElectricity(monthlyBill: 150000, variableElectricityUsed: 150000),
        0,
      );
      expect(
        fixedElectricity(monthlyBill: 500000, variableElectricityUsed: 0),
        500000,
      );
      expect(fixedElectricity(monthlyBill: 0, variableElectricityUsed: 0), 0);
    });
  });

  group('bepUnits', () {
    test('golden: 828 unit', () {
      // FC = 2.500.000 + 4.000.000 + 350.000 + 250.000 + 300.000 = 7.400.000
      // 7.400.000 / 8.944 = 827,37 -> ceil 828
      const fc = 2500000 + 4000000 + 350000 + 250000 + 300000;
      expect(fc, 7400000);
      expect(
        bepUnits(fixedCost: fc, price: 20000, variableCostPerUnit: 11056),
        828,
      );
    });

    test(
      'ceil: pembagian pas tidak dinaikkan, sisa sekecil apa pun dinaikkan',
      () {
        // 89.440 / 8.944 = 10 tepat
        expect(
          bepUnits(fixedCost: 89440, price: 20000, variableCostPerUnit: 11056),
          10,
        );
        // 89.441 / 8.944 = 10,0001 -> 11
        expect(
          bepUnits(fixedCost: 89441, price: 20000, variableCostPerUnit: 11056),
          11,
        );
        // 89.439 / 8.944 = 9,9999 -> 10
        expect(
          bepUnits(fixedCost: 89439, price: 20000, variableCostPerUnit: 11056),
          10,
        );
      },
    );

    test('FC 0 -> 0 unit', () {
      expect(
        bepUnits(fixedCost: 0, price: 20000, variableCostPerUnit: 11056),
        0,
      );
    });

    test('harga == VC atau harga < VC -> null', () {
      expect(
        bepUnits(fixedCost: 7400000, price: 11056, variableCostPerUnit: 11056),
        isNull,
      );
      expect(
        bepUnits(fixedCost: 7400000, price: 10000, variableCostPerUnit: 11056),
        isNull,
      );
    });

    test('nilai besar', () {
      // 8.944 × 10^9 / 8.944 = 10^9 tepat
      expect(
        bepUnits(
          fixedCost: 8944000000000,
          price: 20000,
          variableCostPerUnit: 11056,
        ),
        1000000000,
      );
    });
  });

  group('perDay', () {
    test('golden: 828 / 26 = 31,85 -> 32', () {
      expect(perDay(828, 26), 32);
    });

    test('ceil pada pembagian pas dan tidak pas', () {
      expect(perDay(52, 26), 2); // 2 tepat
      expect(perDay(53, 26), 3); // 2,04 -> 3
      expect(perDay(51, 26), 2); // 1,96 -> 2
      expect(perDay(1, 26), 1); // 0,04 -> 1
      expect(perDay(0, 26), 0);
    });

    test('daysOpen <= 0 -> ArgumentError', () {
      expect(() => perDay(828, 0), throwsArgumentError);
      expect(() => perDay(828, -1), throwsArgumentError);
    });
  });

  group('calculateBep', () {
    test('golden: Q = 1.200 porsi', () {
      // sales = 1.200 × 20.000 = 24.000.000 ; VC = 1.200 × 11.056 = 13.267.200
      // CM = 24.000.000 − 13.267.200 = 10.732.800
      // rasio = 10.732.800 / 24.000.000 = 0,4472 -> 4472
      // BEP Rp = 7.400.000 × 24.000.000 / 10.732.800 = 16.547.406,08 -> 16.547.406
      // laba = 10.732.800 − 7.400.000 = 3.332.800
      // MoS = 3.332.800 / 10.732.800 = 0,310525 -> 3105 bp
      expect(1200 * 20000, 24000000);
      expect(1200 * 11056, 13267200);
      final r = calculateBep(
        fixedCost: 7400000,
        sales: 24000000,
        variableCost: 13267200,
      );
      expect(r.contributionMargin, 10732800);
      expect(r.contributionRatioBp, 4472);
      expect(r.bepRupiah, 16547406);
      expect(r.profit, 3332800);
      expect(r.marginOfSafetyBp, 3105);
    });

    test('golden: MoS sama dengan (sales − BEP) / sales', () {
      // (24.000.000 − 16.547.406,08) / 24.000.000 = 0,310525 -> 3105
      final r = calculateBep(
        fixedCost: 7400000,
        sales: 24000000,
        variableCost: 13267200,
      );
      final viaSales =
          ((24000000 - r.bepRupiah!) * 10000 * 2 + 24000000) ~/ (2 * 24000000);
      expect(r.marginOfSafetyBp, viaSales);
    });

    test('half up rasio: .5 naik, .49 turun', () {
      // CM = 1, sales 20.000: 1 × 10.000 / 20.000 = 0,5 -> 1
      expect(
        calculateBep(
          fixedCost: 1,
          sales: 20000,
          variableCost: 19999,
        ).contributionRatioBp,
        1,
      );
      // CM = 49, sales 1.000.000: 49 × 10.000 / 1.000.000 = 0,49 -> 0
      expect(
        calculateBep(
          fixedCost: 1,
          sales: 1000000,
          variableCost: 999951,
        ).contributionRatioBp,
        0,
      );
      // CM = 2, sales 3: 6.666,67 -> 6667
      expect(
        calculateBep(
          fixedCost: 1,
          sales: 3,
          variableCost: 1,
        ).contributionRatioBp,
        6667,
      );
    });

    test('half up BEP rupiah: .5 naik, .49 turun', () {
      // FC 1, sales 3, VC 1 -> CM 2: 1 × 3 / 2 = 1,5 -> 2 ; laba 1 ; MoS (2−1)/2 = 5000
      final a = calculateBep(fixedCost: 1, sales: 3, variableCost: 1);
      expect(a.bepRupiah, 2);
      expect(a.profit, 1);
      expect(a.marginOfSafetyBp, 5000);
      // FC 49, sales 101, VC 1 -> CM 100: 49 × 101 / 100 = 49,49 -> 49 ; MoS 51/100 = 5100 ; rasio 9900,99 -> 9901
      final b = calculateBep(fixedCost: 49, sales: 101, variableCost: 1);
      expect(b.bepRupiah, 49);
      expect(b.marginOfSafetyBp, 5100);
      expect(b.contributionRatioBp, 9901);
    });

    test('half up MoS positif: 0,5 bp -> 1', () {
      // CM 20.000, FC 19.999: 1 × 10.000 / 20.000 = 0,5 -> 1 ; BEP = 19.999 × 40.000 / 20.000 = 39.998
      final r = calculateBep(
        fixedCost: 19999,
        sales: 40000,
        variableCost: 20000,
      );
      expect(r.marginOfSafetyBp, 1);
      expect(r.bepRupiah, 39998);
      expect(r.profit, 1);
    });

    test('MoS negatif dibulatkan half away from zero', () {
      // CM 20.000, FC 20.001: −1 × 10.000 / 20.000 = −0,5 -> −1 (bukan 0)
      final r = calculateBep(
        fixedCost: 20001,
        sales: 40000,
        variableCost: 20000,
      );
      expect(r.profit, -1);
      expect(r.marginOfSafetyBp, -1);
      expect(r.bepRupiah, 40002); // 20.001 × 40.000 / 20.000 = 40.002
      expect(r.contributionRatioBp, 5000);
    });

    test('laba negatif dan MoS negatif bukan di batas .5', () {
      // CM 3, FC 5: (3−5)/3 = −6.666,67 bp -> −6667 (truncation akan memberi −6666)
      final a = calculateBep(fixedCost: 5, sales: 6, variableCost: 3);
      expect(a.profit, -2);
      expect(a.marginOfSafetyBp, -6667);
      expect(a.bepRupiah, 10); // 5 × 6 / 3 = 10
      // CM 3, FC 4: −1/3 = −3.333,33 -> −3333
      final b = calculateBep(fixedCost: 4, sales: 6, variableCost: 3);
      expect(b.profit, -1);
      expect(b.marginOfSafetyBp, -3333);
      expect(b.bepRupiah, 8);
    });

    test('FC 0 -> BEP 0, MoS 100%', () {
      final r = calculateBep(
        fixedCost: 0,
        sales: 24000000,
        variableCost: 13267200,
      );
      expect(r.bepRupiah, 0);
      expect(r.profit, 10732800);
      expect(r.marginOfSafetyBp, 10000);
    });

    test('CM == 0 -> BEP dan MoS null', () {
      // sales 1.000 = VC 1.000 -> CM 0 ; rasio 0 ; laba = −FC
      final r = calculateBep(fixedCost: 100, sales: 1000, variableCost: 1000);
      expect(r.contributionMargin, 0);
      expect(r.contributionRatioBp, 0);
      expect(r.bepRupiah, isNull);
      expect(r.marginOfSafetyBp, isNull);
      expect(r.profit, -100);
    });

    test('CM < 0 -> BEP dan MoS null, CM dan laba negatif', () {
      // CM = 1.000 − 1.500 = −500 ; rasio −500/1.000 = −5000 ; laba −500 − 100 = −600
      final r = calculateBep(fixedCost: 100, sales: 1000, variableCost: 1500);
      expect(r.contributionMargin, -500);
      expect(r.contributionRatioBp, -5000);
      expect(r.bepRupiah, isNull);
      expect(r.marginOfSafetyBp, isNull);
      expect(r.profit, -600);
      // CM −2 / sales 3 = −6.666,67 -> −6667 (terdekat; sama di aturan half mana pun)
      expect(
        calculateBep(
          fixedCost: 0,
          sales: 3,
          variableCost: 5,
        ).contributionRatioBp,
        -6667,
      );
    });

    test('sales 0 -> rasio null', () {
      // sales 0, VC 0 -> CM 0 -> BEP/MoS null ; laba −FC
      final r = calculateBep(fixedCost: 7400000, sales: 0, variableCost: 0);
      expect(r.contributionMargin, 0);
      expect(r.contributionRatioBp, isNull);
      expect(r.bepRupiah, isNull);
      expect(r.marginOfSafetyBp, isNull);
      expect(r.profit, -7400000);
    });

    test('nilai besar tanpa overflow (FC × sales > 2^63)', () {
      // FC 10^9, sales 10^10, VC 4 × 10^9 -> CM 6 × 10^9
      // FC × sales = 10^19 > 9,22 × 10^18 (batas int64) -> implementasi harus aman overflow
      // BEP = 10^19 / (6 × 10^9) = 1.666.666.666,67 -> 1.666.666.667
      // rasio = 6 × 10^9 / 10^10 = 6000 ; laba = 5 × 10^9 ; MoS = 5/6 = 8333,33 -> 8333
      final r = calculateBep(
        fixedCost: 1000000000,
        sales: 10000000000,
        variableCost: 4000000000,
      );
      expect(r.contributionMargin, 6000000000);
      expect(r.contributionRatioBp, 6000);
      expect(r.bepRupiah, 1666666667);
      expect(r.profit, 5000000000);
      expect(r.marginOfSafetyBp, 8333);
    });
  });

  group('sales mix multi-produk', () {
    // A: Nasi Ayam Goreng  P 20.000, VC 11.056, Q 1.200 -> sales 24.000.000, VC 13.267.200
    // B: Es Teh            P  5.000, VC  1.500, Q   800 -> sales  4.000.000, VC  1.200.000
    // ΣPenjualan = 28.000.000 ; ΣVC = 14.467.200 ; CM = 13.532.800
    // rasio = 13.532.800 / 28.000.000 = 0,483314 -> 4833
    // BEP = 7.400.000 / (1 − 14.467.200/28.000.000) = 7.400.000 × 28.000.000 / 13.532.800
    //     = 15.310.948,21 -> 15.310.948
    // laba = 13.532.800 − 7.400.000 = 6.132.800 ; MoS = 6.132.800 / 13.532.800 = 0,45318 -> 4532
    const salesA = 1200 * 20000, vcA = 1200 * 11056;
    const salesB = 800 * 5000, vcB = 800 * 1500;
    const sales = salesA + salesB, vc = vcA + vcB;

    test('total dari dua produk dengan margin berbeda', () {
      expect(sales, 28000000);
      expect(vc, 14467200);
      final r = calculateBep(
        fixedCost: 7400000,
        sales: sales,
        variableCost: vc,
      );
      expect(r.contributionMargin, 13532800);
      expect(r.contributionRatioBp, 4833);
      expect(r.bepRupiah, 15310948);
      expect(r.profit, 6132800);
      expect(r.marginOfSafetyBp, 4532);
    });

    test(
      'BEP sama dengan FC / (1 − ΣVC/ΣPenjualan) dihitung pecahan eksak',
      () {
        final s = BigInt.from(sales),
            v = BigInt.from(vc),
            f = BigInt.from(7400000);
        // FC / (1 − V/S) = FC × S / (S − V), half up
        final d = s - v;
        final expected = ((f * s * BigInt.two + d) ~/ (d * BigInt.two)).toInt();
        expect(expected, 15310948);
        expect(
          calculateBep(
            fixedCost: 7400000,
            sales: sales,
            variableCost: vc,
          ).bepRupiah,
          expected,
        );
      },
    );

    test(
      'BEP gabungan di antara BEP per produk (margin tinggi menurunkan BEP)',
      () {
        // Es Teh rasio 70% > Nasi 44,72% -> BEP gabungan (15,3 jt) < BEP kalau hanya Nasi (16,5 jt)
        final mix = calculateBep(
          fixedCost: 7400000,
          sales: sales,
          variableCost: vc,
        ).bepRupiah!;
        final nasiOnly = calculateBep(
          fixedCost: 7400000,
          sales: salesA,
          variableCost: vcA,
        ).bepRupiah!;
        final tehOnly = calculateBep(
          fixedCost: 7400000,
          sales: salesB,
          variableCost: vcB,
        ).bepRupiah!;
        // Es Teh saja: 7.400.000 × 4.000.000 / 2.800.000 = 10.571.428,57 -> 10.571.429
        expect(tehOnly, 10571429);
        expect(mix, lessThan(nasiOnly));
        expect(mix, greaterThan(tehOnly));
      },
    );
  });

  group('estimasi vs aktual', () {
    test('golden: actualCostPerPortion(220.000, 1.800) = 122', () {
      // 220.000 / 1.800 = 122,22 -> 122
      expect(
        actualCostPerPortion(
          totalPurchased: 220000,
          weightedPortionsSold: 1800,
        ),
        122,
      );
    });

    test('golden: suggestedPortionsPerUnit(10, 1.800) = 180', () {
      // 1.800 / 10 = 180 tepat
      expect(
        suggestedPortionsPerUnit(
          unitsPurchased: 10,
          weightedPortionsSold: 1800,
        ),
        180,
      );
    });

    test('half up: .5 naik, .49 turun', () {
      // 3 / 2 = 1,5 -> 2 ; 149 / 100 = 1,49 -> 1
      expect(
        actualCostPerPortion(totalPurchased: 3, weightedPortionsSold: 2),
        2,
      );
      expect(
        actualCostPerPortion(totalPurchased: 149, weightedPortionsSold: 100),
        1,
      );
      // 10 / 4 = 2,5 -> 3 ; 149 / 100 = 1,49 -> 1
      expect(
        suggestedPortionsPerUnit(unitsPurchased: 4, weightedPortionsSold: 10),
        3,
      );
      expect(
        suggestedPortionsPerUnit(
          unitsPurchased: 100,
          weightedPortionsSold: 149,
        ),
        1,
      );
    });

    test('pembagi 0 -> null', () {
      expect(
        actualCostPerPortion(totalPurchased: 220000, weightedPortionsSold: 0),
        isNull,
      );
      expect(
        suggestedPortionsPerUnit(unitsPurchased: 0, weightedPortionsSold: 1800),
        isNull,
      );
    });

    test('pembilang 0 -> 0', () {
      expect(
        actualCostPerPortion(totalPurchased: 0, weightedPortionsSold: 1800),
        0,
      );
      expect(
        suggestedPortionsPerUnit(unitsPurchased: 10, weightedPortionsSold: 0),
        0,
      );
    });

    test('jumlah minus -> ArgumentError (bukan null)', () {
      expect(
        () => actualCostPerPortion(
          totalPurchased: 220000,
          weightedPortionsSold: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => suggestedPortionsPerUnit(
          unitsPurchased: -1,
          weightedPortionsSold: 1800,
        ),
        throwsArgumentError,
      );
      expect(
        () => suggestedPortionsPerUnit(
          unitsPurchased: 10,
          weightedPortionsSold: -1,
        ),
        throwsArgumentError,
      );
    });
  });

  group('input hitungan minus pada listrik alat -> ArgumentError', () {
    // Spec: "negative counts throw ArgumentError". Watt dan menit adalah hitungan.
    const t = 144470;
    test('per masak', () {
      expect(
        () =>
            applianceCostPerCook(watt: -1, cookMinutes: 30, tariffSenPerKwh: t),
        throwsArgumentError,
      );
      expect(
        () => applianceCostPerCook(
          watt: 400,
          cookMinutes: -1,
          tariffSenPerKwh: t,
        ),
        throwsArgumentError,
      );
      expect(
        () => applianceCostPerCook(
          watt: 400,
          cookMinutes: 30,
          warmWatt: -1,
          warmMinutes: 240,
          tariffSenPerKwh: t,
        ),
        throwsArgumentError,
      );
      expect(
        () => applianceCostPerCook(
          watt: 400,
          cookMinutes: 30,
          warmWatt: 40,
          warmMinutes: -1,
          tariffSenPerKwh: t,
        ),
        throwsArgumentError,
      );
    });

    test('per porsi', () {
      // watt minus tidak boleh "menetralkan" warm watt: 400×30 + 40×(−300) = 0 tetap harus error
      expect(
        () => applianceCostPerPortion(
          watt: 400,
          cookMinutes: 30,
          warmWatt: 40,
          warmMinutes: -300,
          tariffSenPerKwh: t,
          portionsPerCook: 20,
        ),
        throwsArgumentError,
      );
      expect(
        () => applianceCostPerPortion(
          watt: -400,
          cookMinutes: 30,
          tariffSenPerKwh: t,
          portionsPerCook: 20,
        ),
        throwsArgumentError,
      );
    });
  });

  test(
    'periodEndFrom: satu bulan sejak tanggal mulai, tanpa tumpang tindih',
    () {
      expect(periodEndFrom(DateTime(2026, 9, 17)), DateTime(2026, 10, 16));
      expect(periodEndFrom(DateTime(2026, 12, 1)), DateTime(2026, 12, 31));
      expect(periodEndFrom(DateTime(2026, 12, 17)), DateTime(2027, 1, 16));
      expect(periodEndFrom(DateTime(2026, 1, 31)), DateTime(2026, 2, 27));
      expect(periodEndFrom(DateTime(2026, 2, 1)), DateTime(2026, 2, 28));
    },
  );

  test(
    'periodStartBefore: satu bulan sampai sehari sebelum tanggal dipilih',
    () {
      expect(periodStartBefore(DateTime(2026, 12, 1)), DateTime(2026, 11, 1));
      expect(periodStartBefore(DateTime(2026, 10, 17)), DateTime(2026, 9, 17));
      expect(periodStartBefore(DateTime(2026, 1, 5)), DateTime(2025, 12, 5));
      expect(periodStartBefore(DateTime(2026, 3, 31)), DateTime(2026, 2, 28));
    },
  );

  group('buildBepReport: rentang kustom', () {
    BepReport build(DateTime start, [DateTime? end]) => buildBepReport(
      start: start,
      end: end,
      daysOpen: 26,
      tariffSenPerKwh: 144470,
      products: const [],
      costs: const {},
      consumables: const [],
      sold: [
        SoldItem(
          productId: 'a',
          productName: 'A',
          date: DateTime(2026, 11, 25),
          price: 1000,
          qty: 2,
          lineTotal: 2000,
          hpp: 400,
        ),
      ],
      expenses: const [],
    );

    test('tanpa end = satu bulan penuh', () {
      final r = build(DateTime(2026, 2));
      expect(r.days.length, 28);
      expect(r.end, DateTime(2026, 2, 28));
    });

    test('lintas bulan: hari dihitung dari tanggal awal', () {
      final r = build(DateTime(2026, 11, 20), DateTime(2026, 12, 5));
      expect(r.days.length, 16);
      expect(r.days[5].date, DateTime(2026, 11, 25));
      expect(r.days[5].sales, 2000);
      expect(r.dayOf(DateTime(2026, 11, 25))?.sales, 2000);
      expect(r.dayOf(DateTime(2026, 12, 6)), isNull);
      expect(r.dayOf(DateTime(2026, 11, 19)), isNull);
    });
  });
}
