// Penulis .xlsx minimal (SpreadsheetML): teks, angka, tanggal, dan rumus Excel asli.
// Rumus diberi nilai cache supaya penampil yang tidak menghitung ulang (pratinjau di HP)
// tetap menampilkan angka; Excel/Sheets menghitung ulang saat dibuka (fullCalcOnLoad).

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Gaya sel. Urutan = indeks `cellXfs` di styles.xml.
enum XStyle {
  normal,
  bold,
  rupiah,
  percent,
  boldRupiah,
  wrap,
  title,
  boldPercent,
  date,
  decimal,

  /// Judul kolom tabel: putih tebal di latar biru tua.
  header,

  /// Judul bagian di Ringkasan.
  section,

  /// Sel input yang boleh diubah pemilik (latar kuning).
  input,
  inputRupiah,
  inputDecimal,

  /// Baris total: tebal, latar abu, garis atas.
  total,
  totalRupiah,
  totalPercent,

  /// Keterangan kecil miring abu-abu.
  note,
  good,
  bad,
}

sealed class XCell {
  const XCell(this.style);
  final XStyle style;
}

class XText extends XCell {
  const XText(this.text, [super.style = XStyle.normal]);
  final String text;
}

class XNum extends XCell {
  const XNum(this.value, [super.style = XStyle.normal]);
  final num value;
}

/// Tanggal (tanpa jam) sebagai nomor seri Excel.
class XDate extends XCell {
  const XDate(this.date) : super(XStyle.date);
  final DateTime date;
}

/// Rumus tanpa `=` di depan. [cached] = hasil yang sudah dihitung aplikasi: num, String
/// (termasuk '' untuk hasil kosong), atau null bila tidak ada.
class XFormula extends XCell {
  const XFormula(this.formula, {this.cached, XStyle style = XStyle.normal})
    : super(style);
  final String formula;
  final Object? cached;
}

class XSheet {
  XSheet(
    this.name, {
    this.widths = const [],
    this.freezeRows = 0,
    this.filterRow,
    this.tabColor,
  });
  final String name;

  /// Jumlah baris atas yang dibekukan saat digulir.
  final int freezeRows;

  /// Baris judul kolom yang diberi tombol filter (sampai baris data terakhir).
  final int? filterRow;

  /// Warna tab sheet, RGB hex tanpa '#', mis. '1F4E79'.
  final String? tabColor;

  /// Lebar kolom (satuan karakter), mulai kolom A.
  final List<double> widths;
  final rows = <List<XCell?>>[];

  /// Tambah baris; mengembalikan nomor baris Excel (mulai 1).
  int add(List<XCell?> cells) {
    rows.add(cells);
    return rows.length;
  }

  /// Nomor baris berikutnya yang akan diisi [add].
  int get nextRow => rows.length + 1;
}

/// "A", "B", …, "Z", "AA".
String colName(int index) {
  var n = index + 1;
  var s = '';
  while (n > 0) {
    final r = (n - 1) % 26;
    s = String.fromCharCode(65 + r) + s;
    n = (n - 1) ~/ 26;
  }
  return s;
}

/// Referensi sel lintas sheet, mis. `'Per Produk'!$G$5`.
String ref(String sheet, String col, int row) =>
    "'${sheet.replaceAll("'", "''")}'!\$$col\$$row";

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _num(num v) =>
    v is int || v == v.roundToDouble() ? v.toInt().toString() : v.toString();

final _epoch = DateTime.utc(1899, 12, 30);

String _cell(XCell c, String r) {
  final s = c.style.index == 0 ? '' : ' s="${c.style.index}"';
  return switch (c) {
    XText(:final text) =>
      '<c r="$r"$s t="inlineStr"><is><t xml:space="preserve">${_esc(text)}</t></is></c>',
    XNum(:final value) => '<c r="$r"$s><v>${_num(value)}</v></c>',
    XDate(:final date) =>
      '<c r="$r"$s><v>${DateTime.utc(date.year, date.month, date.day).difference(_epoch).inDays}</v></c>',
    XFormula(:final formula, :final cached) => switch (cached) {
      final num n => '<c r="$r"$s><f>${_esc(formula)}</f><v>${_num(n)}</v></c>',
      final String t =>
        '<c r="$r"$s t="str"><f>${_esc(formula)}</f><v>${_esc(t)}</v></c>',
      _ => '<c r="$r"$s><f>${_esc(formula)}</f></c>',
    },
  };
}

String _sheetXml(XSheet sheet) {
  final b = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">',
    );
  if (sheet.tabColor case final c?) {
    b.write('<sheetPr><tabColor rgb="FF$c"/></sheetPr>');
  }
  b.write('<sheetViews><sheetView workbookViewId="0" showGridLines="0">');
  if (sheet.freezeRows > 0) {
    b.write(
      '<pane ySplit="${sheet.freezeRows}" topLeftCell="A${sheet.freezeRows + 1}" '
      'activePane="bottomLeft" state="frozen"/>',
    );
  }
  b.write('</sheetView></sheetViews>');
  if (sheet.widths.isNotEmpty) {
    b.write('<cols>');
    for (final (i, w) in sheet.widths.indexed) {
      b.write(
        '<col min="${i + 1}" max="${i + 1}" width="$w" customWidth="1"/>',
      );
    }
    b.write('</cols>');
  }
  b.write('<sheetData>');
  for (final (ri, row) in sheet.rows.indexed) {
    b.write('<row r="${ri + 1}">');
    for (final (ci, cell) in row.indexed) {
      if (cell != null) b.write(_cell(cell, '${colName(ci)}${ri + 1}'));
    }
    b.write('</row>');
  }
  b.write('</sheetData>');
  if (sheet.filterRow case final f? when sheet.rows.length >= f) {
    // Sampai baris data terakhir yang bersambung; baris kosong/total di bawahnya tidak ikut.
    var last = f;
    while (last < sheet.rows.length &&
        sheet.rows[last].isNotEmpty &&
        sheet.rows[last].first?.style != XStyle.total) {
      last++;
    }
    b.write(
      '<autoFilter ref="A$f:${colName(sheet.rows[f - 1].length - 1)}$last"/>',
    );
  }
  b.write('</worksheet>');
  return b.toString();
}

// Indeks cellXfs = urutan XStyle. Rupiah dan persen minus tampil merah.
const _styles = r'''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<numFmts count="4"><numFmt numFmtId="164" formatCode="&quot;Rp&quot;\ #,##0;[Red]\-&quot;Rp&quot;\ #,##0"/><numFmt numFmtId="165" formatCode="0.00%;[Red]\-0.00%"/><numFmt numFmtId="166" formatCode="dd/mm/yyyy"/><numFmt numFmtId="167" formatCode="#,##0.00"/></numFmts>
<fonts count="7">
<font><sz val="11"/><name val="Calibri"/></font>
<font><b/><sz val="11"/><name val="Calibri"/></font>
<font><b/><sz val="16"/><color rgb="FF1F4E79"/><name val="Calibri"/></font>
<font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
<font><i/><sz val="10"/><color rgb="FF7F7F7F"/><name val="Calibri"/></font>
<font><b/><sz val="11"/><color rgb="FF2E7D32"/><name val="Calibri"/></font>
<font><b/><sz val="11"/><color rgb="FFC62828"/><name val="Calibri"/></font>
</fonts>
<fills count="6">
<fill><patternFill patternType="none"/></fill>
<fill><patternFill patternType="gray125"/></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FF1F4E79"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFDDEBF7"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFFFF2CC"/><bgColor indexed="64"/></patternFill></fill>
<fill><patternFill patternType="solid"><fgColor rgb="FFF2F2F2"/><bgColor indexed="64"/></patternFill></fill>
</fills>
<borders count="3">
<border><left/><right/><top/><bottom/><diagonal/></border>
<border><left style="thin"><color rgb="FFBFBFBF"/></left><right style="thin"><color rgb="FFBFBFBF"/></right><top style="thin"><color rgb="FFBFBFBF"/></top><bottom style="thin"><color rgb="FFBFBFBF"/></bottom><diagonal/></border>
<border><left/><right/><top style="thin"><color rgb="FF7F7F7F"/></top><bottom style="double"><color rgb="FF7F7F7F"/></bottom><diagonal/></border>
</borders>
<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
<cellXfs count="21">
<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>
<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>
<xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>
<xf numFmtId="164" fontId="1" fillId="0" borderId="0" xfId="0" applyNumberFormat="1" applyFont="1"/>
<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0" applyAlignment="1"><alignment wrapText="1" vertical="top"/></xf>
<xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"/>
<xf numFmtId="165" fontId="1" fillId="0" borderId="0" xfId="0" applyNumberFormat="1" applyFont="1"/>
<xf numFmtId="166" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>
<xf numFmtId="167" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>
<xf numFmtId="0" fontId="3" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>
<xf numFmtId="0" fontId="1" fillId="3" borderId="0" xfId="0" applyFont="1" applyFill="1"/>
<xf numFmtId="0" fontId="0" fillId="4" borderId="1" xfId="0" applyFill="1" applyBorder="1"/>
<xf numFmtId="164" fontId="0" fillId="4" borderId="1" xfId="0" applyNumberFormat="1" applyFill="1" applyBorder="1"/>
<xf numFmtId="167" fontId="0" fillId="4" borderId="1" xfId="0" applyNumberFormat="1" applyFill="1" applyBorder="1"/>
<xf numFmtId="0" fontId="1" fillId="5" borderId="2" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>
<xf numFmtId="164" fontId="1" fillId="5" borderId="2" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1"/>
<xf numFmtId="165" fontId="1" fillId="5" borderId="2" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1"/>
<xf numFmtId="0" fontId="4" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment wrapText="1" vertical="top"/></xf>
<xf numFmtId="0" fontId="5" fillId="0" borderId="0" xfId="0" applyFont="1"/>
<xf numFmtId="0" fontId="6" fillId="0" borderId="0" xfId="0" applyFont="1"/>
</cellXfs>
<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>''';

/// [accent]/[accentLight]: RGB hex warna merek untuk judul kolom/judul dan latar judul bagian.
Uint8List buildXlsx(
  List<XSheet> sheets, {
  String accent = '1F4E79',
  String accentLight = 'DDEBF7',
}) {
  final n = sheets.length;
  final contentTypes = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">',
    )
    ..write(
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>',
    )
    ..write('<Default Extension="xml" ContentType="application/xml"/>')
    ..write(
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
    )
    ..write(
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>',
    );
  for (var i = 1; i <= n; i++) {
    contentTypes.write(
      '<Override PartName="/xl/worksheets/sheet$i.xml" '
      'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
    );
  }
  contentTypes.write('</Types>');

  const rootRels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>';

  final workbook = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" ',
    )
    ..write(
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>',
    );
  final rels = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
    );
  for (final (i, s) in sheets.indexed) {
    workbook.write(
      '<sheet name="${_esc(s.name)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>',
    );
    rels.write(
      '<Relationship Id="rId${i + 1}" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" '
      'Target="worksheets/sheet${i + 1}.xml"/>',
    );
  }
  workbook.write(
    '</sheets><calcPr calcId="191029" fullCalcOnLoad="1"/></workbook>',
  );
  rels
    ..write(
      '<Relationship Id="rId${n + 1}" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" '
      'Target="styles.xml"/>',
    )
    ..write('</Relationships>');

  ArchiveFile file(String name, String content) =>
      ArchiveFile.bytes(name, utf8.encode(content));
  final archive = Archive()
    ..add(file('[Content_Types].xml', contentTypes.toString()))
    ..add(file('_rels/.rels', rootRels))
    ..add(file('xl/workbook.xml', workbook.toString()))
    ..add(file('xl/_rels/workbook.xml.rels', rels.toString()))
    ..add(
      file(
        'xl/styles.xml',
        _styles
            .replaceAll('FF1F4E79', 'FF$accent')
            .replaceAll('FFDDEBF7', 'FF$accentLight'),
      ),
    );
  for (final (i, s) in sheets.indexed) {
    archive.add(file('xl/worksheets/sheet${i + 1}.xml', _sheetXml(s)));
  }
  return ZipEncoder().encodeBytes(archive);
}
