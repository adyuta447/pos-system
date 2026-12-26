import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_kasir/features/pengaturan/holiday_picker.dart';
import 'package:pos_ui/pos_ui.dart';

void main() {
  final year = DateTime.now().year;

  /// Hari [weekday] pertama pada atau setelah [from], supaya tes tidak bergantung pada tahun.
  DateTime on(DateTime from, int weekday) =>
      from.add(Duration(days: (weekday - from.weekday) % 7));
  final sunday = on(DateTime(year, 12, 1), DateTime.sunday);
  final wednesday = on(DateTime(year, 12, 8), DateTime.wednesday);
  final thursday = on(DateTime(year, 12, 15), DateTime.thursday);
  final nextTuesday = on(DateTime(year + 1, 1, 2), DateTime.tuesday);

  Future<void> open(
    WidgetTester t,
    Future<List<PublicHoliday>> Function() fetch,
    StoreSettings draft,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: posTheme(),
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => showHolidayPicker(c, draft, fetch: fetch),
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await t.tap(find.text('buka'));
    await t.pumpAndSettle();
  }

  testWidgets('yang sudah libur disembunyikan, jumlah mengikuti centang', (
    t,
  ) async {
    // Satu Kamis sudah libur tambahan, satu Minggu libur mingguan: keduanya tidak tampil.
    await open(
      t,
      () async => [
        PublicHoliday(sunday, 'Hari Minggu'),
        PublicHoliday(wednesday, 'Cuti Bersama Natal'),
        PublicHoliday(thursday, 'Hari Raya Natal'),
        PublicHoliday(nextTuesday, 'Hari Tahun Baru'),
      ],
      StoreSettings(closedDates: [thursday]),
    );
    expect(find.text('Cuti Bersama Natal'), findsOneWidget);
    expect(find.text('Hari Tahun Baru'), findsOneWidget);
    expect(find.text('Hari Minggu'), findsNothing);
    expect(find.text('Hari Raya Natal'), findsNothing);
    expect(find.text('Tambahkan (2)'), findsOneWidget);

    await t.tap(find.text('Cuti Bersama Natal'));
    await t.pump();
    expect(find.text('Tambahkan (1)'), findsOneWidget);
  });

  testWidgets('tanpa internet: pesan dan Coba lagi', (t) async {
    var calls = 0;
    await open(t, () async {
      calls++;
      throw Exception('offline');
    }, const StoreSettings());
    expect(find.textContaining('Tidak bisa terhubung'), findsOneWidget);
    await t.tap(find.text('Coba lagi'));
    await t.pumpAndSettle();
    expect(calls, 2);
  });
}
