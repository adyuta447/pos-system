import 'package:drift/drift.dart' show Variable;

import 'dart:math';

import 'package:pos_core/pos_core.dart';
import 'package:pos_data/pos_data.dart';

String _key(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// [manual]: sewa, listrik, gas, dll. dicatat sendiri-sendiri.
/// [sewaTermasuk]: satu sewa lapak sudah mencakup listrik dan gas (berkuota).
enum DemoScheme { manual, sewaTermasuk }

/// Data contoh satu bulan warung nasi (tgl 1 s.d. kemarin bulan ini) untuk mencoba BEP:
/// produk + resep, ~70 transaksi/hari, belanja bahan harian sesuai stok, gaji harian, biaya tetap.
/// Hanya untuk debug: menambah data, tidak menghapus apa pun. Atomik: gagal = tidak ada yang tersimpan.
/// Throws [StateError] bila data contoh sudah pernah diisi. Returns jumlah transaksi.
Future<int> seedDemoMonth(
  PosDatabase db, {
  DateTime? today,
  int seed = 42,
  DemoScheme scheme = DemoScheme.manual,
}) async {
  final exists = await db
      .customSelect(
        "SELECT 1 FROM consumables WHERE name = 'Beras 5kg' AND deleted_at IS NULL",
      )
      .get();
  if (exists.isNotEmpty) {
    throw StateError(
      'Data contoh sudah ada. Hapus data situs dulu untuk mengulang.',
    );
  }
  return db.transaction(() async {
    final n = await _seed(db, today, seed, scheme);
    // Data contoh bukan aktivitas pengguna: jangan jadi notifikasi.
    await LocalActivityRepository(db).clearAll();
    return n;
  });
}

Future<int> _seed(
  PosDatabase db,
  DateTime? today,
  int seed,
  DemoScheme scheme,
) async {
  final inRent = scheme == DemoScheme.sewaTermasuk;
  final catalog = LocalCatalogRepository(db);
  final trx = LocalTransactionRepository(db);
  final expense = LocalExpenseRepository(db);
  final rnd = Random(seed);
  final now = today ?? DateTime.now();
  final start = DateTime(now.year, now.month);
  final days = [
    for (
      var d = start;
      d.isBefore(dateOnly(now));
      d = d.add(const Duration(days: 1))
    )
      d,
  ];
  if (days.isEmpty) {
    throw StateError('Tanggal 1: belum ada hari lalu di bulan ini.');
  }

  // --- Bahan (harga pasar 2026, perkiraan).
  Future<String> c(ConsumableView v) => catalog.saveConsumable(v);
  const ing = ConsumableKind.ingredient;
  final beras = await c(
    const ConsumableView(
      id: '',
      name: 'Beras 5kg',
      kind: ing,
      unitLabel: 'g',
      lastPrice: 72000,
      portionsPerUnit: 5000,
    ),
  );
  final ayam = await c(
    const ConsumableView(
      id: '',
      name: 'Ayam potong (8 ptg)',
      kind: ing,
      unitLabel: 'pcs',
      lastPrice: 48000,
      portionsPerUnit: 8,
    ),
  );
  final telur = await c(
    const ConsumableView(
      id: '',
      name: 'Telur 1 rak',
      kind: ing,
      unitLabel: 'pcs',
      lastPrice: 58000,
      portionsPerUnit: 30,
    ),
  );
  final mie = await c(
    const ConsumableView(
      id: '',
      name: 'Mie 1 dus',
      kind: ing,
      unitLabel: 'pcs',
      lastPrice: 115000,
      portionsPerUnit: 40,
    ),
  );
  final teh = await c(
    const ConsumableView(
      id: '',
      name: 'Teh celup 25',
      kind: ing,
      unitLabel: 'pcs',
      lastPrice: 9000,
      portionsPerUnit: 25,
    ),
  );
  final gula = await c(
    const ConsumableView(
      id: '',
      name: 'Gula 1kg',
      kind: ing,
      unitLabel: 'g',
      lastPrice: 18000,
      portionsPerUnit: 1000,
    ),
  );
  final jeruk = await c(
    const ConsumableView(
      id: '',
      name: 'Jeruk peras 1kg',
      kind: ing,
      unitLabel: 'pcs',
      lastPrice: 22000,
      portionsPerUnit: 10,
    ),
  );
  final gas = await c(
    ConsumableView(
      id: '',
      name: 'Gas 5kg',
      kind: ConsumableKind.yieldBased,
      unitLabel: 'tabung',
      lastPrice: 87800,
      portionsPerUnit: 250,
      includedInRent: inRent,
      monthlyQuota: inRent ? 10 : null, // tabung
    ),
  );
  final minyak = await c(
    const ConsumableView(
      id: '',
      name: 'Minyak 2L',
      kind: ConsumableKind.yieldBased,
      unitLabel: 'pouch',
      lastPrice: 36000,
      portionsPerUnit: 120,
    ),
  );
  // --- Produk + resep. Takaran bahan baku disimpan × ingredientAmountScale.
  final catId = await catalog.saveCategory(name: 'Menu Contoh');
  final siapSaji = await catalog.saveSubcategory(
    categoryId: catId,
    name: 'Siap Saji',
  );
  final cepatSaji = await catalog.saveSubcategory(
    categoryId: catId,
    name: 'Cepat Saji',
  );
  final menus =
      <
        ({
          String name,
          int price,
          Map<String, int> ing,
          List<String> shared,

          /// Tambahan di luar bahan yang tidak ditakar (Rp per porsi).
          Map<String, int> extra,
          int lo,
          int hi,
        })
      >[
        (
          name: 'Nasi Ayam Goreng',
          price: 20000,
          ing: {beras: 150, ayam: 1},
          shared: [gas, minyak],
          extra: {'Bumbu racik': 800, 'Kemasan': 500},
          lo: 28,
          hi: 48,
        ),
        (
          name: 'Nasi Telur',
          price: 13000,
          ing: {beras: 150, telur: 1},
          shared: [gas, minyak],
          extra: {'Bumbu racik': 600, 'Kemasan': 500},
          lo: 14,
          hi: 26,
        ),
        (
          name: 'Mie Goreng Telur',
          price: 15000,
          ing: {mie: 1, telur: 1},
          shared: [gas, minyak],
          extra: {'Bumbu racik': 600, 'Kemasan': 500},
          lo: 10,
          hi: 20,
        ),
        (
          name: 'Es Teh',
          price: 5000,
          ing: {teh: 1, gula: 20},
          shared: [],
          extra: {'Es batu': 200},
          lo: 40,
          hi: 70,
        ),
        (
          name: 'Es Jeruk',
          price: 8000,
          ing: {jeruk: 2, gula: 15},
          shared: [],
          extra: {'Es batu': 200},
          lo: 8,
          hi: 18,
        ),
      ];
  final ids = <String>[];
  for (final m in menus) {
    final id = await catalog.saveProduct(
      ProductView(
        id: '',
        name: m.name,
        price: m.price,
        categoryId: catId,
        subcategoryId: m.name.startsWith('Es ') ? cepatSaji : siapSaji,
        stock: 99999,
      ),
      isNew: true,
    );
    ids.add(id);
    await catalog.saveProductCost(
      ProductCost(
        productId: id,
        direct: [
          for (final e in m.extra.entries)
            DirectCost(name: e.key, costPerPortion: e.value),
        ],
        consumables: [
          for (final e in m.ing.entries)
            ConsumableLink(
              consumableId: e.key,
              weight: e.value * ingredientAmountScale,
            ),
          for (final s in m.shared) ConsumableLink(consumableId: s, weight: 1),
        ],
      ),
    );
  }

  // Kemasan beli: (isi, harga).
  final pack = {
    beras: (5000, 72000),
    ayam: (8, 48000),
    telur: (30, 58000),
    mie: (40, 115000),
    teh: (25, 9000),
    gula: (1000, 18000),
    jeruk: (10, 22000),
    if (!inRent) gas: (250, 87800),
    minyak: (120, 36000),
  };
  final names = {
    beras: 'Beras 5kg',
    ayam: 'Ayam potong (8 ptg)',
    telur: 'Telur 1 rak',
    mie: 'Mie 1 dus',
    teh: 'Teh celup 25',
    gula: 'Gula 1kg',
    jeruk: 'Jeruk peras 1kg',
    gas: 'Gas 5kg',
    minyak: 'Minyak 2L',
  };
  final onHand = {for (final id in pack.keys) id: 0};
  Future<void> spend(
    DateTime day,
    String category,
    String item,
    int amount, {
    CostType type = CostType.variable,
    String? consumableId,
    int qty = 1,
    ExpensePaymentSource source = ExpensePaymentSource.cash,
  }) => expense.save(
    category: category,
    item: item,
    amount: amount,
    qty: qty,
    consumableId: consumableId,
    costType: type,
    source: source,
    date: day,
  );

  // --- Tiap hari: rencana porsi -> belanja pagi secukupnya (sisa stok dibawa) -> penjualan.
  // Akhir pekan ramai 30%. Penjualan lewat checkout asli lalu tanggalnya dimundurkan.
  var count = 0;
  for (final day in days) {
    final busy = day.weekday >= DateTime.saturday ? 1.3 : 1.0;
    final pool = <int>[
      for (final (i, m) in menus.indexed)
        for (
          var k = 0;
          k < ((m.lo + rnd.nextInt(m.hi - m.lo + 1)) * busy).round();
          k++
        )
          i,
    ]..shuffle(rnd);

    final need = <String, int>{};
    for (final i in pool) {
      for (final e in menus[i].ing.entries) {
        need[e.key] = (need[e.key] ?? 0) + e.value;
      }
      for (final s in menus[i].shared) {
        need[s] = (need[s] ?? 0) + 1;
      }
    }
    for (final MapEntry(key: id, value: used) in need.entries) {
      final p = pack[id];
      if (p == null) continue;
      final short = used - onHand[id]!;
      final qty = short <= 0 ? 0 : (short + p.$1 - 1) ~/ p.$1;
      if (qty > 0) {
        await spend(
          day,
          'Bahan baku',
          names[id]!,
          qty * p.$2,
          consumableId: id,
          qty: qty,
        );
      }
      onHand[id] = onHand[id]! + qty * p.$1 - used;
    }
    await spend(day, 'Bahan baku', 'Bumbu racik', 50000);
    await spend(day, 'Bahan baku', 'Es batu', 8000 + rnd.nextInt(5) * 1000);
    if (day.day % 3 == 1) {
      await spend(
        day,
        'Kemasan',
        'Plastik & kemasan',
        25000 + rnd.nextInt(3) * 5000,
      );
    }
    // Gaji harian 2 karyawan: biaya tetap yang dibayar tiap hari.
    await spend(
      day,
      'Gaji',
      'Gaji harian 2 karyawan',
      140000,
      type: CostType.fixed,
    );
    if (day.weekday == DateTime.monday) {
      await spend(
        day,
        'Operasional',
        'Iuran kebersihan',
        20000,
        type: CostType.fixed,
      );
    }

    while (pool.isNotEmpty) {
      final take = min(pool.length, 1 + rnd.nextInt(3));
      final lines = <int, int>{};
      for (final i in pool.sublist(0, take)) {
        lines[i] = (lines[i] ?? 0) + 1;
      }
      pool.removeRange(0, take);
      final delivery = rnd.nextInt(10) == 0;
      final cart = Cart(
        items: [
          for (final MapEntry(key: i, value: q) in lines.entries)
            CartItem(
              productId: ids[i],
              name: menus[i].name,
              price: menus[i].price,
              qty: q,
              stock: 99999,
            ),
        ],
        orderType: delivery
            ? deliveryOrderType
            : (rnd.nextBool() ? 'Dine in' : 'Take away'),
        deliveryFee: delivery ? 8000 + rnd.nextInt(8) * 1000 : null,
        deliveryCourier: delivery ? deliveryCouriers[rnd.nextInt(3)] : null,
      );
      final method = rnd.nextInt(3) == 0
          ? PaymentMethod.qrisManual
          : PaymentMethod.cash;
      final t = await trx.checkout(cart, method, received: cart.total);
      final at = day.add(Duration(hours: 10, minutes: rnd.nextInt(11 * 60)));
      count++;
      // Drift simpan DateTime sebagai detik unix. updates: Riwayat/Laporan ikut diperbarui.
      final sec = Variable.withInt(at.millisecondsSinceEpoch ~/ 1000);
      await db.customUpdate(
        'UPDATE transactions SET business_date = ?, created_at = ?, updated_at = ?, receipt_no = ? '
        'WHERE id = ?',
        variables: [
          Variable.withString(_key(day)),
          sec,
          sec,
          Variable.withString('DEMO-${_key(day)}-$count'),
          Variable.withString(t.id),
        ],
        updates: {db.transactions},
      );
      await db.customUpdate(
        'UPDATE stock_movements SET created_at = ?, updated_at = ? WHERE transaction_id = ?',
        variables: [sec, sec, Variable.withString(t.id)],
        updates: {db.stockMovements},
      );
    }
  }

  // --- Biaya tetap bulanan.
  final fixed = [
    if (inRent)
      ('Sewa', 'Sewa lapak (termasuk listrik & gas)', 2500000, 0)
    else
      ('Sewa', 'Sewa tempat', 1500000, 0),
    ('Operasional', 'Satpam', 200000, days.length - 1),
    ('Operasional', 'Internet', 250000, 4),
    ('Operasional', 'Air PDAM', 90000, 9),
    if (!inRent) ('Operasional', 'Listrik PLN', 450000, 9),
  ];
  for (final (cat, item, amount, d) in fixed) {
    await spend(
      days[min(d, days.length - 1)],
      cat,
      item,
      amount,
      type: CostType.fixed,
      source: ExpensePaymentSource.nonCash,
    );
  }
  return count;
}
