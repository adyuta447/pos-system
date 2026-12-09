import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:pos_core/pos_core.dart';

import '../../app/brand_color.dart';
import '../../app/format.dart';
import '../../app/xlsx.dart';

const _sRingkasan = 'Ringkasan';
const _sProduk = 'Per Produk';
const _sPengeluaran = 'Pengeluaran';
const _sHarian = 'BEP Harian';
const _sVariabel = 'Biaya Variabel';
const _sCara = 'Cara Hitung';
const _sDelivery = 'Delivery';
const _sArusKas = 'Arus Kas';
const _sTetap = 'Biaya Tetap';

bool _wholeMonth(DateTime start, DateTime? end) =>
    end == null || (start.day == 1 && end == endOfMonth(start));

/// "Desember 2026" untuk satu bulan penuh, selain itu "1 Des 2026 – 30 Des 2026".
String bepPeriodLabel(DateTime start, DateTime end) => _wholeMonth(start, end)
    ? formatMonth(start)
    : '${formatShortDate(start)} – ${formatShortDate(end)}';

/// Nama file, mis. `Laporan-BEP-2026-11.xlsx`, atau `Laporan-BEP-2026-12-01_2026-12-30.xlsx`
/// untuk rentang kustom.
String bepFileName(DateTime start, [DateTime? end]) {
  String ym(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';
  String ymd(DateTime d) => '${ym(d)}-${d.day.toString().padLeft(2, '0')}';
  return _wholeMonth(start, end)
      ? 'Laporan-BEP-${ym(start)}.xlsx'
      : 'Laporan-BEP-${ymd(start)}_${ymd(end!)}.xlsx';
}

/// Simpan laporan sebagai .xlsx lewat dialog simpan bawaan perangkat (unduhan di web).
/// Mengembalikan nama file, atau null bila dibatalkan.
Future<String?> exportBepExcel(
  BepReport report, {
  String storeName = '',
  int? brandColor,
}) async {
  final bytes = buildBepXlsx(
    report,
    storeName: storeName,
    brandColor: brandColor,
  );
  final name = bepFileName(report.start, report.end);
  final uri = await FilePicker.saveFile(
    fileName: name,
    bytes: bytes,
    mimeType:
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    dialogTitle: 'Simpan laporan BEP',
  );
  return uri == null ? null : name;
}

/// [brandColor] ARGB warna merek toko; null = biru bawaan.
Uint8List buildBepXlsx(
  BepReport report, {
  String storeName = '',
  int? brandColor,
}) => buildXlsx(
  buildBepSheets(report, storeName: storeName, tabColor: excelHex(brandColor)),
  accent: excelHex(brandColor),
  accentLight: excelTintHex(brandColor),
);

const _empty = '';
num? _frac(int? bp) => bp == null ? null : bp / 10000;

/// Sembilan sheet: input berupa nilai biasa, turunan berupa rumus Excel yang bisa diedit pemilik.
List<XSheet> buildBepSheets(
  BepReport r, {
  String storeName = '',
  String tabColor = '1F4E79',
}) {
  final ringkasan = XSheet(
    _sRingkasan,
    widths: [54, 20, 60],
    tabColor: tabColor,
  );
  final produk = XSheet(
    _sProduk,
    widths: [28, 13, 13, 13, 11, 10, 15, 15, 10, 10, 12, 15, 16, 11, 30],
    freezeRows: 1,
    filterRow: 1,
    tabColor: '2E75B6',
  );
  final pengeluaran = XSheet(
    _sPengeluaran,
    widths: [12, 14, 26, 14, 11, 20, 7, 14, 15, 30],
    freezeRows: 1,
    filterRow: 1,
    tabColor: 'C55A11',
  );
  final harian = XSheet(
    _sHarian,
    widths: [12, 15, 17, 17, 11, 11, 15, 15, 18],
    freezeRows: 1,
    filterRow: 1,
    tabColor: '548235',
  );
  final variabel = XSheet(
    _sVariabel,
    widths: [22, 18, 14, 13, 9, 11, 11, 12, 13, 15, 14, 11, 16, 14, 15, 15],
    freezeRows: 1,
    filterRow: 1,
    tabColor: 'BF8F00',
  );
  final cara = XSheet(_sCara, widths: [110], tabColor: '7F7F7F');
  final delivery = XSheet(
    _sDelivery,
    widths: [24, 12, 15, 16, 14],
    tabColor: '7030A0',
  );
  final arusKas = XSheet(
    _sArusKas,
    widths: [12, 16, 16, 16, 18],
    freezeRows: 1,
    filterRow: 1,
    tabColor: '548235',
  );
  final tetap = XSheet(
    _sTetap,
    widths: [28, 16, 10, 16],
    freezeRows: 1,
    filterRow: 1,
    tabColor: 'C55A11',
  );

  // Baris tetap di Ringkasan dipakai rumus sheet lain, jadi ditentukan di awal.
  const rowDays = 5;
  const rowTariff = 6;
  const rowVarElec = 7;
  const rowSales = 10;
  const rowVc = 11;
  const rowCm = 12;
  const rowFixedExp = 14;
  const rowPln = 15;
  const rowFc = 17;
  const rowBep = 18;
  const rowDaily = 19;
  String rg(int row) => ref(_sRingkasan, 'B', row);

  // ---- Pengeluaran: satu baris per catatan, jenis biaya bisa diubah pemilik.
  pengeluaran.add([
    for (final h in [
      'Tanggal',
      'Kategori',
      'Item',
      'Jenis biaya',
      'Tagihan PLN',
      'Bahan',
      'Unit',
      'Sumber kas',
      'Nominal',
      'Catatan',
    ])
      XText(h, XStyle.header),
  ]);
  final consumableNames = {
    for (final c in r.consumables) c.consumable.id: c.consumable.name,
  };
  for (final e in r.expenses) {
    pengeluaran.add([
      XDate(e.businessDate ?? e.createdAt),
      XText(e.category),
      XText(e.item ?? ''),
      XText(e.costType.label),
      XText(e.isPlnBill ? 'Ya' : 'Tidak'),
      XText(consumableNames[e.consumableId] ?? ''),
      e.consumableId == null ? null : XNum(e.qty),
      XText(e.source.label),
      XNum(e.amount, XStyle.rupiah),
      XText(e.note ?? ''),
    ]);
  }
  final amountCol = "'$_sPengeluaran'!\$I:\$I";
  final typeCol = "'$_sPengeluaran'!\$D:\$D";
  final plnCol = "'$_sPengeluaran'!\$E:\$E";

  // ---- Per Produk.
  produk.add([
    for (final h in [
      'Produk',
      'Harga jual',
      'HPP / porsi',
      'Margin / unit',
      'Rasio margin',
      'Terjual',
      'Penjualan',
      'Biaya variabel',
      'BEP unit',
      'BEP / hari',
      'Terjual tanpa HPP',
      'Penjualan tanpa HPP',
      'Margin kontribusi',
      'Porsi margin',
      'Status',
    ])
      XText(h, XStyle.header),
  ]);
  final firstProduct = produk.nextRow;
  // Baris total sudah diketahui sebelum produk ditulis: dipakai rumus porsi margin.
  final totalRowAhead = firstProduct + r.products.length;
  for (final p in r.products) {
    final n = produk.nextRow;
    final status = p.hppMissing
        ? 'HPP belum diatur'
        : p.qtyWithoutHpp > 0
        ? 'Sebagian terjual sebelum HPP diatur'
        : p.bepUnits == null
        ? 'Harga tidak menutup HPP'
        : 'OK';
    final ratio = p.hpp == null
        ? null
        : calculateBep(
            fixedCost: 0,
            sales: p.price,
            variableCost: p.hpp!,
          ).contributionRatioBp;
    produk.add([
      XText(p.name),
      XNum(p.price, XStyle.rupiah),
      if (p.hpp case final h?) XNum(h, XStyle.rupiah) else null,
      XFormula(
        'IF(C$n="","",B$n-C$n)',
        cached: p.marginPerUnit ?? _empty,
        style: XStyle.rupiah,
      ),
      XFormula(
        'IF(OR(C$n="",B$n=0),"",D$n/B$n)',
        cached: _frac(ratio) ?? _empty,
        style: XStyle.percent,
      ),
      XNum(p.qtySold),
      XNum(p.sales, XStyle.rupiah),
      XNum(p.variableCost, XStyle.rupiah),
      XFormula(
        'IF(OR(C$n="",D$n<=0),"",ROUNDUP(${rg(rowFc)}/D$n,0))',
        cached: p.bepUnits ?? _empty,
      ),
      XFormula(
        'IF(I$n="","",ROUNDUP(I$n/${rg(rowDays)},0))',
        cached: p.bepUnitsPerDay ?? _empty,
      ),
      XNum(p.qtyWithoutHpp),
      XNum(p.salesWithoutHpp, XStyle.rupiah),
      XFormula(
        'IF(C$n="","",G$n-H$n)',
        cached: p.hpp == null ? _empty : p.sales - p.variableCost,
        style: XStyle.rupiah,
      ),
      XFormula(
        'IF(OR(M$n="",N(\$M\$$totalRowAhead)<=0),"",M$n/\$M\$$totalRowAhead)',
        cached: p.hpp == null || r.bep.contributionMargin <= 0
            ? _empty
            : (p.sales - p.variableCost) / r.bep.contributionMargin,
        style: XStyle.percent,
      ),
      XText(status, switch (status) {
        'OK' => XStyle.good,
        _ => XStyle.bad,
      }),
    ]);
  }
  final lastProduct = produk.nextRow - 1;
  final totalRow = produk.nextRow;
  final hasProducts = lastProduct >= firstProduct;
  assert(totalRow == totalRowAhead);
  XCell total(String col, int cached, [XStyle style = XStyle.totalRupiah]) =>
      hasProducts
      ? XFormula(
          'SUM($col$firstProduct:$col$lastProduct)',
          cached: cached,
          style: style,
        )
      : XNum(0, style);
  const blank = XText('', XStyle.total);
  produk.add([
    const XText('Total (hanya produk ber-HPP)', XStyle.total),
    blank,
    blank,
    blank,
    blank,
    total('F', r.products.fold(0, (s, p) => s + p.qtySold), XStyle.total),
    total('G', r.salesWithHpp),
    total('H', r.variableCost),
    blank,
    blank,
    total('K', r.products.fold(0, (s, p) => s + p.qtyWithoutHpp), XStyle.total),
    total('L', r.salesWithoutHpp),
    total('M', r.bep.contributionMargin),
    blank,
    blank,
  ]);
  final missing = r.missingHpp;
  if (missing.isNotEmpty) {
    produk
      ..add([])
      ..add([
        XText(
          'Peringatan: ${missing.length} produk HPP belum diatur (${missing.map((p) => p.name).join(', ')}). '
          'Penjualannya ada di kolom "tanpa HPP" dan tidak dihitung di BEP.',
          XStyle.bad,
        ),
      ]);
  }

  // ---- Ringkasan.
  final bep = r.bep;
  final cm = bep.contributionMargin;
  ringkasan
    ..add([
      XText(
        'Laporan BEP${storeName.isEmpty ? '' : ' — $storeName'}',
        XStyle.title,
      ),
    ])
    ..add([const XText('Periode'), XText(bepPeriodLabel(r.start, r.end))])
    ..add([])
    ..add([
      const XText('Input (sel kuning boleh diubah)', XStyle.section),
      const XText('', XStyle.section),
      const XText('', XStyle.section),
    ])
    ..add([
      const XText('Hari buka (periode laporan)'),
      XNum(r.daysOpen, XStyle.input),
    ])
    ..add([
      const XText('Tarif listrik (Rp/kWh)'),
      XNum(r.tariffSenPerKwh / 100, XStyle.inputDecimal),
    ])
    ..add([
      const XText('Listrik alat yang sudah masuk HPP'),
      XNum(r.variableElectricity, XStyle.inputRupiah),
    ])
    ..add([])
    ..add([
      const XText('Laba (variable costing)', XStyle.section),
      const XText('', XStyle.section),
      const XText('', XStyle.section),
    ])
    ..add([
      const XText('Penjualan ber-HPP'),
      XFormula(
        ref(_sProduk, 'G', totalRow),
        cached: r.salesWithHpp,
        style: XStyle.rupiah,
      ),
    ])
    ..add([
      const XText('Biaya variabel (HPP terjual)'),
      XFormula(
        ref(_sProduk, 'H', totalRow),
        cached: r.variableCost,
        style: XStyle.rupiah,
      ),
    ])
    ..add([
      const XText('Margin kontribusi'),
      XFormula('B$rowSales-B$rowVc', cached: cm, style: XStyle.boldRupiah),
    ])
    ..add([
      const XText('Rasio margin kontribusi'),
      XFormula(
        'IF(B$rowSales=0,"",B$rowCm/B$rowSales)',
        cached: _frac(bep.contributionRatioBp) ?? _empty,
        style: XStyle.percent,
      ),
    ])
    ..add([
      const XText('Pengeluaran biaya tetap (selain PLN)'),
      XFormula(
        'SUMIFS($amountCol,$typeCol,"${CostType.fixed.label}",$plnCol,"<>Ya")',
        cached: r.fixedExpenses,
        style: XStyle.rupiah,
      ),
    ])
    ..add([
      const XText('Tagihan PLN'),
      XFormula(
        'SUMIFS($amountCol,$plnCol,"Ya")',
        cached: r.plnBill,
        style: XStyle.rupiah,
      ),
    ])
    ..add([
      const XText('Listrik tetap (PLN − listrik alat)'),
      XFormula(
        'MAX(0,B$rowPln-B$rowVarElec)',
        cached: r.fixedElectricityCost,
        style: XStyle.rupiah,
      ),
    ])
    ..add([
      const XText('Biaya tetap', XStyle.total),
      XFormula(
        'B$rowFixedExp+B${rowPln + 1}',
        cached: r.fixedCost,
        style: XStyle.totalRupiah,
      ),
    ])
    ..add([
      const XText('BEP penjualan (Rp)', XStyle.total),
      XFormula(
        'IF(B$rowCm<=0,"",ROUND(B$rowFc*B$rowSales/B$rowCm,0))',
        cached: bep.bepRupiah ?? _empty,
        style: XStyle.totalRupiah,
      ),
    ])
    ..add([
      const XText('BEP harian (Rp)'),
      XFormula(
        'IF(B$rowBep="","",ROUNDUP(B$rowBep/B$rowDays,0))',
        cached: r.dailyBepRupiah ?? _empty,
        style: XStyle.rupiah,
      ),
    ])
    ..add([
      const XText('Laba', XStyle.total),
      XFormula(
        'B$rowCm-B$rowFc',
        cached: bep.profit,
        style: XStyle.totalRupiah,
      ),
    ])
    ..add([
      const XText('Margin keamanan'),
      XFormula(
        'IF(B$rowCm<=0,"",(B$rowCm-B$rowFc)/B$rowCm)',
        cached: _frac(bep.marginOfSafetyBp) ?? _empty,
        style: XStyle.percent,
      ),
    ])
    ..add([])
    ..add([
      const XText('Arus kas', XStyle.section),
      const XText('', XStyle.section),
      const XText('', XStyle.section),
    ]);
  final rowAllSales = ringkasan.nextRow;
  ringkasan
    ..add([
      const XText('Semua penjualan'),
      XFormula(
        '${ref(_sProduk, 'G', totalRow)}+${ref(_sProduk, 'L', totalRow)}',
        cached: r.totalSales,
        style: XStyle.rupiah,
      ),
    ])
    ..add([
      const XText('Semua pengeluaran (kas keluar, termasuk belanja bahan)'),
      XFormula('SUM($amountCol)', cached: r.cashOut, style: XStyle.rupiah),
    ])
    ..add([
      const XText('Selisih kas', XStyle.total),
      XFormula(
        'B$rowAllSales-B${rowAllSales + 1}',
        cached: r.cashFlow,
        style: XStyle.totalRupiah,
      ),
    ]);
  assert(ringkasan.rows.length == rowAllSales + 2);
  // Keterangan singkat di kolom C supaya Ringkasan bisa dibaca tanpa sheet Cara Hitung.
  const notes = {
    rowDays: 'Dipakai membagi BEP bulanan jadi target harian.',
    rowTariff: 'Untuk listrik alat per porsi (sheet Biaya Variabel).',
    rowVarElec:
        'Bagian tagihan PLN yang sudah dihitung di HPP lewat listrik alat.',
    rowSales: 'Hanya penjualan produk yang sudah punya HPP.',
    rowVc: 'HPP snapshot × jumlah terjual.',
    rowCm: 'Sisa penjualan untuk menutup biaya tetap.',
    rowFixedExp: 'Pengeluaran berjenis Biaya Tetap, selain tagihan PLN.',
    rowFc: 'Total yang harus ditutup margin kontribusi tiap bulan.',
    rowBep: 'Penjualan minimal sebulan supaya tidak rugi.',
    rowDaily: 'Target penjualan per hari buka.',
  };
  for (final MapEntry(key: row, value: note) in notes.entries) {
    ringkasan.rows[row - 1].add(XText(note, XStyle.note));
  }
  if (missing.isNotEmpty) {
    ringkasan
      ..add([])
      ..add([
        XText(
          'Peringatan: ${missing.length} produk HPP belum diatur — penjualan '
          '${formatRupiah(r.salesWithoutHpp)} tidak dihitung di BEP dan laba. Lihat sheet $_sProduk.',
          XStyle.bad,
        ),
      ]);
  }

  // ---- BEP Harian.
  harian.add([
    for (final h in [
      'Tanggal',
      'Penjualan',
      'Penjualan ber-HPP',
      'Target BEP harian',
      '% tercapai',
      'Status',
      'HPP terjual',
      'Margin kontribusi',
      'Sisa biaya tetap',
    ])
      XText(h, XStyle.header),
  ]);
  final firstDay = harian.nextRow;
  var left = r.fixedCost;
  for (final d in r.days) {
    final n = harian.nextRow;
    final pct = progressBp(d.sales, r.dailyBepRupiah);
    left -= d.contributionMargin;
    harian.add([
      XDate(d.date),
      XNum(d.sales, XStyle.rupiah),
      XNum(d.salesWithHpp, XStyle.rupiah),
      XFormula(
        rg(rowDaily),
        cached: r.dailyBepRupiah ?? _empty,
        style: XStyle.rupiah,
      ),
      XFormula(
        'IF(OR(D$n="",D$n=0),"",B$n/D$n)',
        cached: _frac(pct) ?? _empty,
        style: XStyle.percent,
      ),
      XFormula(
        'IF(E$n="","",IF(E$n>=1,"Tercapai","Belum"))',
        cached: pct == null ? _empty : (pct >= 10000 ? 'Tercapai' : 'Belum'),
      ),
      XNum(d.variableCost, XStyle.rupiah),
      XFormula('C$n-G$n', cached: d.contributionMargin, style: XStyle.rupiah),
      XFormula(
        'MAX(0,${rg(rowFc)}-SUM(H\$$firstDay:H$n))',
        cached: left < 0 ? 0 : left,
        style: XStyle.rupiah,
      ),
    ]);
  }

  // ---- Biaya Variabel: estimasi vs aktual per bahan.
  variabel.add([
    for (final h in [
      'Bahan / alat',
      'Jenis',
      'Harga terakhir',
      'Porsi / unit',
      'Watt',
      'Menit pakai',
      'Watt hangat',
      'Menit hangat',
      'Porsi / pakai',
      'Estimasi Rp/porsi',
      'Total dibeli',
      'Unit dibeli',
      'Porsi terjual (berbobot)',
      'Aktual Rp/porsi',
      'Saran porsi/unit',
      'Selisih Rp/porsi',
    ])
      XText(h, XStyle.header),
  ]);
  for (final u in r.consumables) {
    final c = u.consumable;
    final n = variabel.nextRow;
    final isYield = c.kind.purchased;
    final est = u.estimatedCostPerPortion;
    final diff = est == null || u.actualCostPerPortion == null
        ? null
        : u.actualCostPerPortion! - est;
    XCell? opt(int? v) => v == null ? null : XNum(v);
    variabel.add([
      XText(c.name),
      XText(c.kind.label),
      if (isYield) XNum(c.lastPrice, XStyle.rupiah) else null,
      if (isYield) opt(c.portionsPerUnit) else null,
      if (isYield) null else opt(c.watt),
      if (isYield) null else opt(c.cookMinutes),
      if (isYield) null else XNum(c.warmWatt),
      if (isYield) null else XNum(c.warmMinutes),
      if (isYield) null else opt(c.portionsPerCook),
      XFormula(
        isYield
            ? 'IF(N(D$n)>0,ROUND(C$n/D$n,0),"")'
            : 'IF(N(I$n)>0,ROUND((E$n*F$n+G$n*H$n)*${rg(rowTariff)}/(60*1000*I$n),0),"")',
        cached: est ?? _empty,
        style: XStyle.rupiah,
      ),
      XNum(u.totalPurchased, XStyle.rupiah),
      XNum(u.unitsPurchased),
      XNum(u.weightedPortionsSold),
      XFormula(
        'IF(M$n=0,"",ROUND(K$n/M$n,0))',
        cached: u.actualCostPerPortion ?? _empty,
        style: XStyle.rupiah,
      ),
      XFormula(
        'IF(L$n=0,"",ROUND(M$n/L$n,0))',
        cached: u.suggestedPortionsPerUnit ?? _empty,
      ),
      XFormula(
        'IF(OR(N$n="",J$n=""),"",N$n-J$n)',
        cached: diff ?? _empty,
        style: XStyle.rupiah,
      ),
    ]);
  }

  // ---- Delivery: catatan ongkir per pesanan, ringkasan berupa rumus.
  delivery
    ..add([
      const XText(
        'Ongkir ditagih ke pelanggan dan ikut total struk; tidak dihitung di BEP dan laba.',
        XStyle.note,
      ),
    ])
    ..add([]);
  final firstDelivery = delivery.nextRow + 7;
  final lastDelivery = firstDelivery + r.deliveries.length - 1;
  final feeRange =
      'E$firstDelivery:E${lastDelivery < firstDelivery ? firstDelivery : lastDelivery}';
  final courierRange =
      'C$firstDelivery:C${lastDelivery < firstDelivery ? firstDelivery : lastDelivery}';
  delivery
    ..add([const XText('Order delivery'), XNum(r.deliveries.length)])
    ..add([
      const XText('Total ongkir'),
      XFormula(
        'SUM($feeRange)',
        cached: r.deliveryFeeTotal,
        style: XStyle.rupiah,
      ),
    ])
    ..add([
      const XText('Rata-rata ongkir per order'),
      XFormula(
        'IF(COUNT($feeRange)=0,"",ROUND(AVERAGE($feeRange),0))',
        cached: r.deliveryFeeAverage ?? _empty,
        style: XStyle.rupiah,
      ),
    ])
    ..add([
      const XText('Ongkir belum diisi'),
      XFormula(
        'COUNTA($courierRange)-COUNT($feeRange)',
        cached: r.deliveryFeeMissing,
      ),
    ])
    ..add([
      const XText('Per kurir'),
      XText(
        [
          for (final MapEntry(:key, :value) in r.deliveryFeeByCourier.entries)
            '$key ${formatRupiah(value)}',
        ].join(', '),
      ),
    ])
    ..add([]);
  delivery.add([
    for (final h in [
      'No. struk',
      'Tanggal',
      'Kurir',
      'Total makanan',
      'Ongkir',
    ])
      XText(h, XStyle.header),
  ]);
  assert(delivery.nextRow == firstDelivery);
  for (final d in r.deliveries) {
    delivery.add([
      XText(d.receiptNo),
      XDate(d.date),
      // Kurir selalu terisi supaya COUNTA menghitung semua order.
      XText(d.courier ?? '-'),
      XNum(d.foodTotal, XStyle.rupiah),
      if (d.fee case final f?)
        XNum(f, XStyle.rupiah)
      else
        const XText('Ongkir belum diisi'),
    ]);
  }

  // ---- Arus Kas: masuk dari BEP Harian, keluar dari Pengeluaran (SUMIFS per tanggal).
  arusKas.add([
    for (final h in [
      'Tanggal',
      'Kas masuk',
      'Kas keluar',
      'Selisih',
      'Saldo berjalan',
    ])
      XText(h, XStyle.header),
  ]);
  final dateCol = "'$_sPengeluaran'!\$A:\$A";
  final outByDay = r.cashOutByDay;
  final firstCash = arusKas.nextRow;
  var balance = 0;
  for (final (i, d) in r.days.indexed) {
    final n = arusKas.nextRow;
    final out = outByDay[d.date] ?? 0;
    balance += d.sales - out;
    arusKas.add([
      XDate(d.date),
      XFormula(
        ref(_sHarian, 'B', firstDay + i),
        cached: d.sales,
        style: XStyle.rupiah,
      ),
      XFormula(
        'SUMIFS($amountCol,$dateCol,A$n)',
        cached: out,
        style: XStyle.rupiah,
      ),
      XFormula('B$n-C$n', cached: d.sales - out, style: XStyle.rupiah),
      XFormula('SUM(D\$$firstCash:D$n)', cached: balance, style: XStyle.rupiah),
    ]);
  }
  final lastCash = arusKas.nextRow - 1;
  if (lastCash >= firstCash) {
    final inTotal = r.days.fold(0, (s, d) => s + d.sales);
    final outTotal = outByDay.entries
        .where((e) => !e.key.isBefore(r.start) && !e.key.isAfter(r.end))
        .fold(0, (s, e) => s + e.value);
    arusKas.add([
      const XText('Total', XStyle.total),
      XFormula(
        'SUM(B$firstCash:B$lastCash)',
        cached: inTotal,
        style: XStyle.totalRupiah,
      ),
      XFormula(
        'SUM(C$firstCash:C$lastCash)',
        cached: outTotal,
        style: XStyle.totalRupiah,
      ),
      XFormula(
        'SUM(D$firstCash:D$lastCash)',
        cached: inTotal - outTotal,
        style: XStyle.totalRupiah,
      ),
      const XText('', XStyle.total),
    ]);
  }

  // ---- Biaya Tetap: per item, angka ditarik dari Pengeluaran supaya ikut bila diedit.
  tetap.add([
    for (final h in ['Item', 'Kategori', 'Dicatat', 'Total'])
      XText(h, XStyle.header),
  ]);
  final itemCol = "'$_sPengeluaran'!\$C:\$C";
  final fixedItems = <String, (String, int, int)>{};
  for (final e in r.expenses) {
    if (e.costType != CostType.fixed) continue;
    final item = e.item ?? '';
    final g = fixedItems[item];
    fixedItems[item] = (e.category, (g?.$2 ?? 0) + 1, (g?.$3 ?? 0) + e.amount);
  }
  final firstFixed = tetap.nextRow;
  final fixedLabel = CostType.fixed.label;
  for (final MapEntry(key: item, value: (category, count, sum))
      in fixedItems.entries) {
    final n = tetap.nextRow;
    tetap.add([
      XText(item),
      XText(category),
      XFormula('COUNTIFS($itemCol,A$n,$typeCol,"$fixedLabel")', cached: count),
      XFormula(
        'SUMIFS($amountCol,$itemCol,A$n,$typeCol,"$fixedLabel")',
        cached: sum,
        style: XStyle.rupiah,
      ),
    ]);
  }
  final lastFixed = tetap.nextRow - 1;
  tetap.add([
    const XText('Total pengeluaran biaya tetap', XStyle.total),
    const XText('', XStyle.total),
    const XText('', XStyle.total),
    lastFixed >= firstFixed
        ? XFormula(
            'SUM(D$firstFixed:D$lastFixed)',
            cached: fixedItems.values.fold<int>(0, (s, g) => s + g.$3),
            style: XStyle.totalRupiah,
          )
        : const XNum(0, XStyle.totalRupiah),
  ]);
  tetap
    ..add([])
    ..add([
      const XText(
        'Tagihan PLN ikut di sini sebagai pengeluaran; di Ringkasan yang dihitung biaya tetap hanya '
        'sisa PLN setelah dikurangi listrik alat yang sudah masuk HPP.',
        XStyle.note,
      ),
    ]);

  // ---- Cara Hitung.
  for (final (i, line) in _howTo.indexed) {
    cara.add([XText(line, i == 0 ? XStyle.title : XStyle.wrap)]);
  }

  return [
    ringkasan,
    produk,
    pengeluaran,
    harian,
    variabel,
    cara,
    delivery,
    arusKas,
    tetap,
  ];
}

const _howTo = [
  'Cara hitung',
  'Sel berisi angka biasa adalah input: boleh diubah, sel rumus ikut berubah. Sel rumus '
      '(margin, rasio, BEP unit, BEP rupiah, margin keamanan) dihitung otomatis oleh Excel.',
  'Biaya Variabel (HPP) = biaya yang bisa dihitung per porsi: bahan baku, kemasan, minyak, gas, '
      'dan listrik alat khusus (rice cooker, blender).',
  'Biaya Tetap = overhead yang tidak bisa dihitung per porsi: sewa, gaji tetap, internet, air, '
      'penyusutan, dan sisa tagihan PLN (kulkas, lampu).',
  'Gas/minyak per porsi = harga beli ÷ porsi per unit. Porsi per unit awalnya perkiraan, lalu '
      'dikoreksi dari porsi terjual di antara pembelian.',
  'Listrik alat per porsi = (watt × menit pakai + watt hangat × menit hangat) × tarif Rp/kWh '
      '÷ (60 × 1000 × porsi per sekali pakai).',
  'Listrik tetap = tagihan PLN − listrik alat yang sudah masuk HPP (tidak kurang dari 0).',
  'Margin kontribusi = penjualan − biaya variabel. Rasio margin = margin kontribusi ÷ penjualan.',
  'BEP unit per produk = biaya tetap ÷ (harga jual − HPP), dibulatkan ke atas. Artinya: bila hanya '
      'produk ini yang dijual, sebanyak itu porsi supaya balik modal.',
  'BEP penjualan (Rp) = biaya tetap ÷ (1 − biaya variabel ÷ penjualan) = biaya tetap × penjualan '
      '÷ margin kontribusi. Memakai campuran penjualan (sales mix) bulan ini.',
  'BEP harian = BEP penjualan ÷ hari buka, dibulatkan ke atas.',
  'Margin keamanan = (margin kontribusi − biaya tetap) ÷ margin kontribusi = (penjualan − BEP) '
      '÷ penjualan. Minus berarti belum balik modal.',
  'Arus kas vs laba: belanja bahan baku di Pengeluaran adalah kas keluar. Di laba yang dihitung '
      'adalah HPP dari yang terjual, jadi belanja bahan tidak dihitung dua kali.',
  'Produk dengan status "HPP belum diatur" tidak dihitung di BEP, laba, maupun biaya variabel. '
      'Atur HPP-nya di menu Produk supaya laporan lengkap.',
  'Ongkir delivery ditagih ke pelanggan dan ikut total struk. Di BEP dan laba tidak dihitung '
      '(hanya produk); bayaran driver dicatat di Pengeluaran.',
  'Penjualan memakai total per item di struk (harga × jumlah), tanpa pajak yang ditambahkan.',
  'Estimasi vs aktual (sheet Biaya Variabel): aktual = total dibeli ÷ porsi terjual (berbobot); '
      'saran porsi per unit = porsi terjual ÷ unit dibeli. Bila jauh berbeda, perbarui porsi per '
      'unit di menu Produk → Bahan & alat.',
];
