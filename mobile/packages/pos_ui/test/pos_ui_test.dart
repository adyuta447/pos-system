import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_core/pos_core.dart';
import 'package:pos_ui/pos_ui.dart';

Widget _wrap(Widget child, {double width = 400}) => MaterialApp(
  theme: posTheme(),
  home: Scaffold(
    body: Center(
      child: SizedBox(width: width, child: child),
    ),
  ),
);

String _rp(int v) => 'Rp$v';

void main() {
  setUpAll(() async {
    // Metrik font asli, supaya cek overflow sama dengan di tablet.
    final inter = FontLoader('packages/pos_ui/Inter');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      final bytes = File('assets/fonts/Inter-$w.ttf').readAsBytesSync();
      inter.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await inter.load();
  });

  testWidgets('PosButton calls back and disables without a callback', (
    t,
  ) async {
    var taps = 0;
    await t.pumpWidget(
      _wrap(
        Column(
          children: [
            PosButton.primary(label: 'Bayar', onPressed: () => taps++),
            const PosButton.danger(label: 'Void', onPressed: null),
            PosButton.secondary(
              label: 'Batal',
              onPressed: () {},
              size: PosButtonSize.sm,
            ),
          ],
        ),
      ),
    );
    await t.tap(find.text('Bayar'));
    await t.tap(
      find.text('Bayar'),
    ); // terkunci selama jeda: tidak dihitung dua kali
    await t.tap(find.text('Void'));
    expect(taps, 0, reason: 'aksi utama menunggu jeda singkat');
    await t.pump(posActionDelay);
    expect(taps, 1);
    await t.pump();
    // PRD: tap target minimal 48dp.
    expect(
      t.getSize(find.byType(PosButton).last).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets(
    'PaymentMethodBadge shows the method icon and fits the table column',
    (t) async {
      await t.pumpWidget(
        _wrap(
          Row(
            children: [
              for (final m in PaymentMethod.values)
                SizedBox(
                  width: 84,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: PaymentMethodBadge(m),
                  ),
                ),
            ],
          ),
        ),
      );
      expect(find.byIcon(LucideIcons.banknote), findsOneWidget);
      expect(find.byIcon(LucideIcons.qrCode), findsOneWidget);
      expect(find.text('Tunai'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('StockBadge is solid and OrderTypeBadge shows its icon', (
    t,
  ) async {
    await t.pumpWidget(
      _wrap(
        const Column(
          children: [
            StockBadge(
              product: ProductView(
                id: 'a',
                name: 'A',
                price: 1,
                categoryId: 'c',
                stock: 0,
              ),
            ),
            OrderTypeBadge('Take away'),
            OrderTypeBadge('Dine in'),
          ],
        ),
      ),
    );
    expect(t.widget<Text>(find.text('Habis')).style?.color, Colors.white);
    final box = t.widget<Container>(
      find
          .ancestor(of: find.text('Habis'), matching: find.byType(Container))
          .first,
    );
    expect((box.decoration! as BoxDecoration).color, PosColors.red);
    expect(find.byIcon(LucideIcons.shoppingBag), findsOneWidget);
    expect(find.byIcon(LucideIcons.utensils), findsOneWidget);
  });

  testWidgets('PriceText and PosAvatar format their data', (t) async {
    await t.pumpWidget(
      _wrap(
        const Row(
          children: [
            PriceText(1250000),
            PosAvatar(name: 'rina novita'),
          ],
        ),
      ),
    );
    expect(find.text('Rp1.250.000'), findsOneWidget);
    expect(find.text('RN'), findsOneWidget);
  });

  testWidgets('ProductTile shows stock state and ignores taps when sold out', (
    t,
  ) async {
    var taps = 0;
    const p = ProductView(
      id: '1',
      name: 'Kopi',
      price: 18000,
      categoryId: 'c',
      stock: 3,
      minStock: 5,
    );
    await t.pumpWidget(
      _wrap(
        SizedBox(
          height: 104,
          child: ProductTile(product: p, qty: 2, onTap: () => taps++),
        ),
      ),
    );
    expect(find.text('Sisa 3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    await t.tap(find.text('Kopi'));
    await t.pumpWidget(
      _wrap(
        SizedBox(
          height: 104,
          child: ProductTile(
            product: p.copyWith(stock: 0),
            onTap: () => taps++,
          ),
        ),
      ),
    );
    expect(find.text('Habis'), findsOneWidget);
    await t.tap(find.text('Kopi'));
    expect(taps, 1);
  });

  testWidgets('QtyStepper disables plus at the stock limit', (t) async {
    var minus = 0;
    await t.pumpWidget(
      _wrap(QtyStepper(qty: 3, onMinus: () => minus++, onPlus: null)),
    );
    await t.tap(find.bySemanticsLabel('Kurangi'));
    await t.tap(find.bySemanticsLabel('Tambah'));
    expect(minus, 1);
  });

  testWidgets('TotalsSummary hides the tax row without a label', (t) async {
    await t.pumpWidget(
      _wrap(
        const TotalsSummary(
          subtotal: 10000,
          taxLabel: null,
          tax: 0,
          total: 10000,
        ),
      ),
    );
    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.textContaining('PPN'), findsNothing);
    await t.pumpWidget(
      _wrap(
        const TotalsSummary(
          subtotal: 10000,
          taxLabel: 'PPN 11%',
          tax: 1100,
          total: 11100,
        ),
      ),
    );
    expect(find.text('PPN 11%'), findsOneWidget);
    expect(find.text('Rp11.100'), findsOneWidget);
  });

  testWidgets('SearchField, CategoryChip and PosSegmented report changes', (
    t,
  ) async {
    String? query;
    var chip = 0;
    int? seg;
    await t.pumpWidget(
      _wrap(
        Column(
          children: [
            SearchField(hint: 'Cari', onChanged: (v) => query = v),
            CategoryChip(
              label: 'Kopi',
              count: 4,
              selected: false,
              onTap: () => chip++,
            ),
            PosSegmented(
              labels: const ['Tunai', 'QRIS'],
              selected: 0,
              onChanged: (i) => seg = i,
            ),
          ],
        ),
      ),
    );
    await t.enterText(find.byType(TextField), 'teh');
    await t.tap(find.text('Kopi'));
    await t.tap(find.text('QRIS'));
    expect((query, chip, seg), ('teh', 1, 1));
  });

  testWidgets('SubcategoryFilterBar shows Semua <kategori> and reports picks', (
    t,
  ) async {
    String? picked = 'unset';
    ProductView p(String id, String? sub) => ProductView(
      id: id,
      name: id,
      price: 1,
      categoryId: 'mkn',
      subcategoryId: sub,
    );
    await t.pumpWidget(
      _wrap(
        SubcategoryFilterBar(
          categoryName: 'Makanan',
          subcategories: const [
            SubcategoryView(id: 'siap', categoryId: 'mkn', name: 'Siap Saji'),
            SubcategoryView(id: 'cepat', categoryId: 'mkn', name: 'Cepat Saji'),
          ],
          products: [p('a', 'siap'), p('b', 'siap'), p('c', 'cepat')],
          selectedId: null,
          onSelected: (id) => picked = id,
        ),
        width: 700,
      ),
    );
    expect(find.text('Semua Makanan'), findsOneWidget);
    await t.tap(find.text('Siap Saji'));
    expect(picked, 'siap');
    await t.tap(find.text('Semua Makanan'));
    expect(picked, isNull);
  });

  testWidgets('PaymentSheet blocks cash below the total and fills Uang pas', (
    t,
  ) async {
    var received = 0;
    var confirmed = 0;
    Widget sheet() => _wrap(
      SizedBox(
        height: 480,
        child: PaymentSheet(
          total: 41800,
          method: PaymentMethod.cash,
          onMethodChanged: (_) {},
          received: received,
          onReceivedChanged: (v) => received = v,
          onConfirm: () => confirmed++,
        ),
      ),
      width: 760,
    );
    await t.pumpWidget(sheet());
    // Pilihan metode memakai ikon yang sama dengan badge riwayat.
    expect(find.byIcon(LucideIcons.banknote), findsOneWidget);
    expect(find.byIcon(LucideIcons.qrCode), findsOneWidget);
    await t.tap(find.text('Konfirmasi pembayaran'));
    expect(confirmed, 0);
    await t.tap(find.text('Uang pas'));
    expect(received, 41800);
    await t.pumpWidget(sheet());
    expect(find.text('Kembalian Rp0'), findsOneWidget);
    await t.tap(find.text('Konfirmasi pembayaran'));
    await t.pump(posActionDelay);
    expect(confirmed, 1);
    await t.pump();
    await t.tap(find.text('5'));
    expect(received, 418005);
  });

  testWidgets('ReceiptPreview renders every line without overflow', (t) async {
    final lines = [
      const ReceiptLine('KOPI LARIS', bold: true),
      ReceiptLine('-' * 32),
      const ReceiptLine('TOTAL'),
    ];
    await t.pumpWidget(
      _wrap(
        SizedBox(height: 300, child: ReceiptPreview(lines: lines, chars: 32)),
        width: 320,
      ),
    );
    expect(find.text('KOPI LARIS'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'SummaryCard, AlertBanner and ShareBar show full content without overflow',
    (t) async {
      await t.pumpWidget(
        _wrap(
          Column(
            children: [
              const SummaryCard(
                title: 'Laba',
                rows: [
                  (
                    'Belanja bahan tertaut yang labelnya panjang sekali',
                    'Rp15.983.400',
                  ),
                ],
                totalLabel: 'Selisih',
                totalValue: 'Rp1.234.567.890',
                footer: 'Catatan kaki',
              ),
              const AlertBanner(
                'Peringatan yang cukup panjang supaya membungkus ke baris kedua.',
              ),
              const ShareBar(label: '120%', fraction: 1.2),
              PosBadge('Tercapai', tone: PosBadgeTone.success, solid: true),
            ],
          ),
          width: 300,
        ),
      );
      expect(find.text('Rp1.234.567.890'), findsOneWidget);
      expect(
        find.textContaining('Peringatan yang cukup panjang'),
        findsOneWidget,
      );
      expect(find.text('120%'), findsOneWidget);
      // Badge solid: latar warna penuh, bukan latar pucat.
      final badge = t.widget<Container>(
        find.descendant(
          of: find.byType(PosBadge),
          matching: find.byType(Container),
        ),
      );
      expect((badge.decoration! as BoxDecoration).color, PosColors.green);
      expect(t.takeException(), isNull);
    },
  );

  group('dialog', () {
    Future<void> open(WidgetTester t, WidgetBuilder builder) async {
      await t.pumpWidget(
        MaterialApp(
          theme: posTheme(),
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () =>
                  showPosDialog<void>(context: c, builder: builder),
              child: const Text('buka'),
            ),
          ),
        ),
      );
      await t.tap(find.text('buka'));
      await t.pumpAndSettle();
    }

    final noop = [
      PosButton.primary(
        label: 'Simpan',
        size: PosButtonSize.md,
        onPressed: () {},
      ),
    ];

    testWidgets(
      'stays open when the area outside is tapped, closes with X when clean',
      (t) async {
        await open(
          t,
          (_) => PosFormDialog(
            title: 'Judul',
            body: const Text('isi'),
            actions: noop,
          ),
        );
        await t.tapAt(const Offset(5, 5));
        await t.pumpAndSettle();
        expect(find.text('isi'), findsOneWidget);
        await t.tap(find.byTooltip('Tutup'));
        await t.pumpAndSettle();
        expect(find.text('isi'), findsNothing);
      },
    );

    Widget form(GlobalKey<FormState> key) => PosFormDialog(
      title: 'Judul',
      formKey: key,
      actions: noop,
      body: TextFormField(decoration: const InputDecoration(labelText: 'Nama')),
    );

    testWidgets('X on an untouched form closes without asking', (t) async {
      final key = GlobalKey<FormState>();
      await open(t, (_) => form(key));
      await t.tap(find.byTooltip('Tutup'));
      await t.pumpAndSettle();
      expect(find.text('Buang perubahan?'), findsNothing);
      expect(find.text('Judul'), findsNothing);
    });

    testWidgets('X on a changed form asks before discarding', (t) async {
      final key = GlobalKey<FormState>();
      await open(t, (_) => form(key));
      await t.enterText(find.byType(TextFormField), 'abc');
      await t.pump(); // dialog membangun ulang setelah isian berubah
      await t.tap(find.byTooltip('Tutup'));
      await t.pumpAndSettle();
      expect(find.text('Buang perubahan?'), findsOneWidget);
      await t.tap(find.text('Lanjut mengisi'));
      await t.pumpAndSettle();
      expect(find.text('Buang perubahan?'), findsNothing);
      expect(find.text('Judul'), findsOneWidget); // dialog isian tetap terbuka
      await t.tap(find.byTooltip('Tutup').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Buang'));
      await t.pumpAndSettle();
      expect(find.text('Judul'), findsNothing);
    });

    testWidgets('busy dialog cannot be closed', (t) async {
      await open(
        t,
        (_) => PosFormDialog(
          title: 'Judul',
          busy: true,
          body: const Text('isi'),
          actions: noop,
        ),
      );
      await t.tap(find.byTooltip('Tutup'), warnIfMissed: false);
      await t.pumpAndSettle();
      expect(find.text('isi'), findsOneWidget);
    });

    testWidgets('notice dialog has a close button that dismisses it', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          theme: posTheme(),
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () => showNotice(c, title: 'Info', message: 'pesan'),
              child: const Text('buka'),
            ),
          ),
        ),
      );
      await t.tap(find.text('buka'));
      await t.pumpAndSettle();
      expect(find.text('pesan'), findsOneWidget);
      await t.tap(find.byTooltip('Tutup'));
      await t.pumpAndSettle();
      expect(find.text('pesan'), findsNothing);
    });
  });

  testWidgets(
    'PaymentSheet QRIS lets the cashier send the QR only when it is set',
    (t) async {
      var sent = 0;
      Widget sheet({VoidCallback? onShare}) => _wrap(
        SizedBox(
          height: 520,
          child: PaymentSheet(
            total: 36000,
            method: PaymentMethod.qrisManual,
            onMethodChanged: (_) {},
            received: 0,
            onReceivedChanged: (_) {},
            onConfirm: () {},
            onShareQris: onShare,
          ),
        ),
        width: 760,
      );
      // Belum ada gambar: tidak ada tombol kirim, ada petunjuk memasangnya.
      await t.pumpWidget(sheet());
      expect(find.text('Kirim QRIS ke pelanggan'), findsNothing);
      expect(find.textContaining('Pengaturan > Toko'), findsOneWidget);

      await t.pumpWidget(sheet(onShare: () => sent++));
      await t.tap(find.text('Kirim QRIS ke pelanggan'));
      expect(sent, 1);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('HeaderButton and HeaderSegmented share one height', (t) async {
    var picked = 0;
    await t.pumpWidget(
      _wrap(
        Row(
          children: [
            HeaderButton.pickDate(onPressed: () => picked++),
            HeaderButton.primary(
              label: 'Tambah',
              icon: LucideIcons.plus,
              onPressed: () {},
            ),
            HeaderSegmented(
              width: 200,
              labels: const ['A', 'B'],
              selected: 0,
              onChanged: (_) {},
            ),
          ],
        ),
        width: 700,
      ),
    );
    await t.tap(find.text('Ganti tanggal'));
    expect(picked, 1);
    final heights = {
      t.getSize(find.widgetWithText(PosButton, 'Ganti tanggal')).height,
      t.getSize(find.widgetWithText(PosButton, 'Tambah')).height,
      t.getSize(find.byType(PosSegmented)).height,
    };
    expect(heights, {48.0});
    expect(t.takeException(), isNull);
  });

  test('SalesBarChart: batas sumbu bulat dan label ringkas', () {
    expect(SalesBarChart.niceMax(0), 1);
    expect(SalesBarChart.niceMax(133000), 200000);
    expect(SalesBarChart.niceMax(210000), 250000);
    expect(SalesBarChart.niceMax(100000), 100000);
    expect(SalesBarChart.compact(1500000), '1,5jt');
    expect(SalesBarChart.compact(25000), '25rb');
    expect(SalesBarChart.compact(500), '500');
  });

  testWidgets(
    'SalesBarChart: garis kedua ikut batas sumbu dan legenda bernilai',
    (t) async {
      await t.pumpWidget(
        _wrap(
          const SizedBox(
            height: 260,
            child: SalesBarChart(
              line: true,
              height: 120,
              seriesLabel: 'Terjual',
              compare: [50000, 150000],
              bars: [(label: '1', value: 20000), (label: '2', value: 40000)],
              format: _rp,
            ),
          ),
        ),
      );
      expect(find.text('Target'), findsOneWidget);
      expect(find.text('Rp40000'), findsOneWidget); // nilai terakhir tiap garis
      expect(find.text('Rp150000'), findsOneWidget);
      expect(find.text('200rb'), findsOneWidget); // niceMax(150rb), bukan 40rb
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'OptionRow: centang memberi latar dan menampilkan kontrol tambahan',
    (t) async {
      var on = false;
      await t.pumpWidget(
        StatefulBuilder(
          builder: (c, set) => _wrap(
            OptionRow(
              label: 'Beras',
              caption: 'Rp72.000 / 5.000 g',
              checked: on,
              onChanged: (v) => set(() => on = v),
              trailing: const Text('Takaran'),
            ),
            width: 500,
          ),
        ),
      );
      Color? bg() => t
          .widget<Material>(
            find
                .descendant(
                  of: find.byType(OptionRow),
                  matching: find.byType(Material),
                )
                .first,
          )
          .color;
      expect(bg(), Colors.transparent);
      expect(find.text('Takaran'), findsNothing);
      await t.tap(find.byType(PosCheckbox));
      await t.pumpAndSettle();
      expect(on, isTrue);
      expect(bg(), PosColors.rowSelected);
      expect(find.text('Takaran'), findsOneWidget);
      await t.tap(find.text('Beras')); // tap label juga mengubah
      await t.pumpAndSettle();
      expect(on, isFalse);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('NotificationBell: lencana hanya yang belum dibaca', (t) async {
    var pressed = 0;
    await t.pumpWidget(
      _wrap(
        NotificationBell(
          onPressed: () => pressed++,
          items: const [
            PosNotification(title: 'A', message: 'a', urgent: true),
            PosNotification(title: 'B', message: 'b', unread: false),
          ],
        ),
      ),
    );
    expect(find.text('1'), findsOneWidget);
    await t.tap(find.byTooltip('Notifikasi'));
    expect(pressed, 1);
    await t.pumpWidget(
      _wrap(NotificationBell(items: const [], onPressed: () {})),
    );
    expect(find.text('0'), findsNothing); // tanpa lencana
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'NotificationCenterPage: semua baris, tap langsung ke tujuan, Bersihkan',
    (t) async {
      var tapped = 0;
      var cleared = 0;
      await t.pumpWidget(
        _wrap(
          NotificationCenterPage(
            onClear: () => cleared++,
            items: [
              PosNotification(
                title: '2 produk HPP belum diatur',
                message: 'Es Teh, Kopi',
                urgent: true,
                onTap: () => tapped++,
              ),
              const PosNotification(
                title: 'Produk ditambah: Kopi',
                message: 'Kopi',
                time: 'Hari ini 14:59',
                unread: false,
              ),
            ],
          ),
        ),
      );
      expect(find.text('Notification Center'), findsOneWidget);
      expect(find.text('Produk ditambah: Kopi'), findsOneWidget);
      expect(find.text('Hari ini 14:59'), findsOneWidget);
      await t.tap(find.text('2 produk HPP belum diatur'));
      expect(tapped, 1);
      await t.tap(find.text('Bersihkan'));
      expect(cleared, 1);

      await t.pumpWidget(_wrap(const NotificationCenterPage(items: [])));
      expect(find.text('Belum ada notifikasi'), findsOneWidget);
      expect(find.text('Bersihkan'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'showPosRangePicker: dua ketukan = rentang, masa depan terkunci',
    (t) async {
      t.view.physicalSize = const Size(800, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      DateSpan? result;
      final today = DateTime(2026, 12, 15);
      await t.pumpWidget(
        MaterialApp(
          theme: posTheme(),
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () async => result = await showPosRangePicker(
                c,
                title: 'Pilih tanggal',
                initial: (from: today, to: today),
                lastDate: today,
                format: (d) => '${d.day}/${d.month}',
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      );
      await t.tap(find.text('buka'));
      await t.pumpAndSettle();
      await t.tap(find.text('20')); // melewati lastDate: diabaikan
      await t.tap(find.text('3'));
      await t.tap(find.text('10'));
      await t.pump();
      expect(find.text('3/12 – 10/12'), findsOneWidget);
      await t.tap(find.text('Pilih'));
      await t.pumpAndSettle();
      expect(result, (from: DateTime(2026, 12, 3), to: DateTime(2026, 12, 10)));
    },
  );
}
