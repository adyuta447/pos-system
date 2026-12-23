import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_kasir/app/brand_color.dart';
import 'package:pos_kasir/features/laporan/bep_export.dart';
import 'package:pos_kasir/features/pengaturan/settings_forms.dart';
import 'package:pos_ui/pos_ui.dart';

void main() {
  test('hex Excel dan tint', () {
    expect(excelHex(null), '1F4E79');
    expect(excelHex(0xFFC62828), 'C62828');
    expect(excelTintHex(0xFF000000), 'D9D9D9'); // 85% putih
  });

  test('Excel memakai warna merek di styles', () {
    final r = buildBepReport(
      start: DateTime(2026, 11),
      daysOpen: 26,
      tariffSenPerKwh: defaultPlnTariffSen,
      costs: const {},
      products: const [],
      sold: const [],
      expenses: const [],
      consumables: const [],
    );
    final zip = ZipDecoder().decodeBytes(
      buildBepXlsx(r, brandColor: 0xFFC62828),
    );
    final styles = utf8.decode(
      zip.findFile('xl/styles.xml')!.content as List<int>,
    );
    expect(styles, contains('FFC62828'));
    expect(styles, isNot(contains('FF1F4E79')));
  });

  testWidgets('tombol utama dan palet ikut warna merek', (t) async {
    const brand = Color(0xFFC62828);
    StoreSettings? changed;
    await t.pumpWidget(
      MaterialApp(
        theme: posTheme(brand: brand),
        home: Scaffold(
          body: Column(
            children: [
              PosButton.primary(label: 'Bayar', onPressed: () {}),
              BrandColorField(
                draft: const StoreSettings(brandColor: 0xFF123456),
                onChanged: (s) => changed = s,
              ),
            ],
          ),
        ),
      ),
    );
    final button = t.widget<TextButton>(find.byType(TextButton).first);
    expect(button.style!.backgroundColor!.resolve({}), brand);
    // Warna hasil logo (bukan preset) tampil sebagai pilihan pertama.
    expect(find.byTooltip('Dari logo'), findsOneWidget);
    await t.tap(find.byTooltip('Merah'));
    expect(changed?.brandColor, 0xFFC62828);
    await t.tap(find.byTooltip('Hitam'));
    expect(changed?.brandColor, isNull);
  });
}
