import assert from "node:assert/strict";
import { test } from "node:test";

const { toPosTxn, toPosTxnDetail, toBranchItem, txnStatusParam, txnMethodParam } = await import(new URL("./mappers.ts", import.meta.url));

const dto = {
  id: "t-1", branch_id: "b-1", branch_name: "Cabang Sudirman", cashier_id: "c-1", cashier_name: "Sari",
  receipt_no: "INV-20261128-0001", business_date: "2026-11-28", order_type: "Dine in", payment_method: "cash",
  subtotal: 25000, tax_amount: 0, total: 25000, received: 50000, change_amount: 25000, status: "completed",
  created_at: "2026-11-28T08:05:00Z",
};

test("toPosTxn memetakan contoh API-CONTRACT", () => {
  const t = toPosTxn(dto);
  assert.equal(t.receiptNo, "INV-20261128-0001");
  assert.equal(t.method, "Tunai");
  assert.equal(t.status, "Selesai");
  assert.equal(t.total, 25000);
  assert.equal(t.date, "28 Nov 2026");
  assert.equal(t.branchName, "Cabang Sudirman");
  assert.equal(t.cashier, "Sari");
  assert.equal(t.orderType, "Reguler");
});

test("toPosTxn: voided, qris, online, received null", () => {
  const t = toPosTxn({ ...dto, status: "voided", payment_method: "qris", order_type: "GoFood Online", received: null });
  assert.equal(t.status, "Dibatalkan");
  assert.equal(t.method, "QRIS");
  assert.equal(t.orderType, "Online");
});

test("toPosTxn: nama kasir kosong jatuh ke '—'", () => {
  assert.equal(toPosTxn({ ...dto, cashier_name: "" }).cashier, "—");
});

test("toBranchItem: nonaktif, alamat null", () => {
  const b = toBranchItem({ id: "b-1", umkm_id: "m-1", name: "Sudirman", address: null, phone: "", is_active: false }, "Warung Maju");
  assert.equal(b.status, "Nonaktif");
  assert.equal(b.city, "");
  assert.equal(b.umkmName, "Warung Maju");
});

test("filter UI dipetakan balik ke query API", () => {
  assert.equal(txnStatusParam("Selesai"), "completed");
  assert.equal(txnStatusParam("Dibatalkan"), "voided");
  assert.equal(txnStatusParam("Semua"), undefined);
  assert.equal(txnMethodParam("Tunai"), "cash");
  assert.equal(txnMethodParam("QRIS"), "qris");
  assert.equal(txnMethodParam("Semua"), undefined);
});

const { withLicense, reportFromSummary } = await import(new URL("./mappers.ts", import.meta.url));
const branch = { id: "b-1", name: "Sudirman", umkmName: "Warung", city: "", adminName: "", status: "Aktif", licenseKey: "", validUntil: "", monthlyFee: 0 };
const lic = (o) => ({ id: "l-1", branch_id: "b-1", license_key: "ABCD-1234", status: "active", expires_at: "2026-12-28T00:00:00Z", ...o });

test("withLicense: lisensi aktif mengisi kunci dan masa aktif", () => {
  const b = withLicense(branch, [lic({})]);
  assert.equal(b.licenseKey, "ABCD-1234");
  assert.equal(b.licenseId, "l-1");
  assert.equal(b.validUntil, "28 Des 2026");
  assert.equal(b.status, "Aktif");
});

test("withLicense: hanya lisensi unused berarti menunggu aktivasi", () => {
  assert.equal(withLicense(branch, [lic({ status: "unused", expires_at: null })]).status, "Menunggu Aktivasi");
});

test("withLicense: tanpa lisensi atau cabang nonaktif berarti Nonaktif", () => {
  assert.equal(withLicense(branch, []).status, "Nonaktif");
  assert.equal(withLicense({ ...branch, status: "Nonaktif" }, [lic({})]).status, "Nonaktif");
  assert.equal(withLicense(branch, [lic({ status: "revoked" })]).status, "Nonaktif");
});

test("withLicense: lisensi cabang lain diabaikan", () => {
  assert.equal(withLicense(branch, [lic({ branch_id: "b-2" })]).licenseKey, "");
});

const summary = {
  from: "2026-11-01", to: "2026-11-30", period: "daily",
  totals: { revenue: 75000, transactions: 3, tax_amount: 0 },
  payment_methods: [{ payment_method: "cash", revenue: 50000, transactions: 2 }, { payment_method: "qris", revenue: 25000, transactions: 1 }],
  branches: [{ branch_id: "b-1", branch_name: "Sudirman", revenue: 75000, transactions: 3 }],
  series: [],
};

test("reportFromSummary: pemasukan dari API, pengeluaran belum ada data", () => {
  const r = reportFromSummary(summary, [branch]);
  assert.equal(r.pemasukan, 75000);
  assert.equal(r.validTxnCount, 3);
  assert.equal(r.qrisMasuk, 25000);
  assert.equal(r.tunaiMasuk, 50000);
  assert.equal(r.pengeluaran, null);
  assert.equal(r.selisihBersih, null);
  assert.equal(r.branchRows[0].income, 75000);
  assert.equal(r.branchRows[0].expense, null);
  assert.equal(r.branchRows[0].branch.name, "Sudirman");
});

test("reportFromSummary: summary belum dimuat menghasilkan null", () => {
  const r = reportFromSummary(null, []);
  assert.equal(r.pemasukan, null);
  assert.deepEqual(r.branchRows, []);
});

test("settingsInfo: pajak dan metode bayar dari pengaturan cabang", async () => {
  const { settingsInfo } = await import(new URL("./mappers.ts", import.meta.url));
  const base = { tax_enabled: false, tax_name: "PPN", tax_rate_bp: 1100, tax_inclusive: false, qris_image_url: "" };
  assert.deepEqual(settingsInfo(base), { tax: "Tidak dikenakan", methods: "Tunai" });
  assert.deepEqual(settingsInfo({ ...base, tax_enabled: true, qris_image_url: "https://x/q.png" }), { tax: "PPN 11%", methods: "Tunai, QRIS" });
  assert.deepEqual(settingsInfo({ ...base, tax_enabled: true, tax_rate_bp: 1050, tax_inclusive: true }).tax, "PPN 10,5% (termasuk harga)");
  assert.equal(settingsInfo(null), null);
});

test("toOwnerAccount: owner dari API jadi baris tabel admin", async () => {
  const { toOwnerAccount } = await import(new URL("./mappers.ts", import.meta.url));
  const a = toOwnerAccount({ id: "o-1", name: "Budi", email: "budi@x.id", is_active: true, umkm_count: 2 });
  assert.equal(a.role, "owner");
  assert.equal(a.branchId, "all");
  assert.equal(a.branchLabel, "2 UMKM");
  assert.equal(a.status, "Aktif");
  assert.equal(a.lastLogin, "—");
  assert.equal(toOwnerAccount({ id: "o-2", name: "X", email: "x@x.id", is_active: false, umkm_count: 0 }).status, "Nonaktif");
});

test("toBranchAdminAccount: admin cabang dari API jadi baris tabel admin", async () => {
  const { toBranchAdminAccount } = await import(new URL("./mappers.ts", import.meta.url));
  const a = toBranchAdminAccount({ id: "w-1", branch_id: "b-1", branch_name: "Cabang Sudirman", umkm_id: "m-1", name: "Siti", email: "siti@x.id", is_active: true });
  assert.equal(a.role, "branch_admin");
  assert.equal(a.branchId, "b-1");
  assert.equal(a.branchLabel, "Cabang Sudirman");
  assert.equal(a.status, "Aktif");
});

const { toPayment } = await import(new URL("./mappers.ts", import.meta.url));

const pay = {
  id: "s-1", umkm_id: "u-1", umkm_name: "Kopi Nusantara", branch_id: "b-1", branch_name: "Cabang Sudirman",
  amount: 150000, payment_method: "transfer", status: "pending", notes: "", has_proof: true,
  created_at: "2026-11-29T18:30:00Z",
};

test("toPayment: pending transfer", () => {
  const p = toPayment(pay);
  assert.equal(p.method, "Transfer");
  assert.equal(p.status, "Menunggu");
  assert.equal(p.licenseKey, "");
  assert.equal(p.expiresAt, "");
  assert.equal(p.hasProof, true);
  assert.equal(p.umkmName, "Kopi Nusantara");
  // 18:30Z = 01:30 WIB keesokan harinya.
  assert.equal(p.submittedAt, "30 Nov 2026");
});

test("toPayment: confirmed qris dengan lisensi", () => {
  const p = toPayment({ ...pay, payment_method: "qris", status: "confirmed", license_key: "POS1.a.b", expires_at: "2026-12-30T00:00:00+07:00" });
  assert.equal(p.method, "QRIS");
  assert.equal(p.status, "Dikonfirmasi");
  assert.equal(p.licenseKey, "POS1.a.b");
  assert.equal(p.expiresAt, "30 Des 2026");
  assert.equal(p.licenseRevoked, false);
});

test("toPayment: lisensi dicabut", () => {
  const p = toPayment({ ...pay, status: "confirmed", license_key: "POS1.a.b", license_status: "revoked" });
  assert.equal(p.licenseRevoked, true);
  assert.equal(toPayment({ ...pay, status: "confirmed", license_key: "POS1.a.b", license_status: "active" }).licenseRevoked, false);
});

test("toPayment: rejected meneruskan notes", () => {
  const p = toPayment({ ...pay, status: "rejected", notes: "Bukti buram", umkm_name: undefined, branch_name: undefined });
  assert.equal(p.status, "Ditolak");
  assert.equal(p.notes, "Bukti buram");
  assert.equal(p.branchName, "");
});

const detailDto = {
  ...dto,
  items: [
    { id: "ti-1", product_id: "p-1", product_name: "Kopi Susu", price: 9000, qty: 2, line_total: 18000, hpp: 5000 },
    { id: "ti-2", product_id: "p-2", product_name: "Roti Bakar", price: 7000, qty: 1, line_total: 7000, hpp: null },
  ],
  delivery_fee: 8000,
  delivery_fee_charged: true,
  delivery_courier: "GoSend",
};

test("toPosTxnDetail memetakan item dan data delivery", () => {
  const d = toPosTxnDetail(detailDto);
  assert.equal(d.receiptNo, "INV-20261128-0001");
  assert.equal(d.total, 25000);
  assert.deepEqual(d.items, [
    { id: "ti-1", productName: "Kopi Susu", qty: 2, price: 9000, lineTotal: 18000, hpp: 5000 },
    { id: "ti-2", productName: "Roti Bakar", qty: 1, price: 7000, lineTotal: 7000, hpp: null },
  ]);
  assert.equal(d.deliveryFee, 8000);
  assert.equal(d.deliveryFeeCharged, true);
  assert.equal(d.deliveryCourier, "GoSend");
});

test("toPosTxnDetail: delivery null dan items kosong/tidak ada", () => {
  const d = toPosTxnDetail({ ...dto, items: [], delivery_fee: null, delivery_fee_charged: false, delivery_courier: null });
  assert.deepEqual(d.items, []);
  assert.equal(d.deliveryFee, null);
  assert.equal(d.deliveryFeeCharged, false);
  assert.equal(d.deliveryCourier, null);
  const noItems = toPosTxnDetail({ ...dto, delivery_fee: null, delivery_fee_charged: false, delivery_courier: null });
  assert.deepEqual(noItems.items, []);
});

const { toCashEntry } = await import(new URL("./mappers.ts", import.meta.url));

const expenseDto = {
  id: "exp-1",
  umkm_id: "m-1",
  branch_id: "b-1",
  branch_name: "Cabang Sudirman",
  business_date: "2026-12-17",
  category: "Bahan baku",
  item: "Biji Kopi",
  note: "Arabika",
  qty: 2,
  amount: 150000,
  payment_source: "cash",
  cost_type: "variable",
  is_pln_bill: false,
  created_at: "2026-12-17T08:00:00Z",
  updated_at: "2026-12-17T08:00:00Z",
};

test("toCashEntry: memetakan expense cash dengan item, qty > 1, dan note", () => {
  const e = toCashEntry(expenseDto);
  assert.equal(e.id, "exp-1");
  assert.equal(e.branchId, "b-1");
  assert.equal(e.branchName, "Cabang Sudirman");
  assert.equal(e.category, "Bahan baku");
  assert.equal(e.note, "Biji Kopi (2x) — Arabika");
  assert.equal(e.source, "Tunai (Laci)");
  assert.equal(e.amount, 150000);
  assert.equal(e.date, "17 Des 2026");
});

test("toCashEntry: non_cash serta variasi item/qty/note null", () => {
  assert.equal(toCashEntry({ ...expenseDto, payment_source: "non_cash" }).source, "Non-tunai");
  assert.equal(toCashEntry({ ...expenseDto, item: "Gula", qty: 1, note: null }).note, "Gula");
  assert.equal(toCashEntry({ ...expenseDto, item: null, qty: 1, note: "Token listrik" }).note, "Token listrik");
  assert.equal(toCashEntry({ ...expenseDto, item: null, qty: 1, note: null }).note, "—");
});

test("reportFromSummary: mengisi pengeluaran dan laba bersih saat finance tersedia", () => {
  const summary = {
    from: "2026-12-17", to: "2026-12-17", period: "daily",
    totals: { revenue: 500000, transactions: 10, tax_amount: 0 },
    payment_methods: [{ payment_method: "cash", revenue: 300000, transactions: 6 }, { payment_method: "qris", revenue: 200000, transactions: 4 }],
    branches: [{ branch_id: "b-1", branch_name: "Sudirman", revenue: 500000, transactions: 10 }],
    series: [],
  };
  const finance = {
    from: "2026-12-17", to: "2026-12-17", period: "daily",
    branches: [{ branch_id: "b-1", branch_name: "Sudirman", sales: 500000, tax_amount: 0, hpp: 200000, sales_without_hpp: 0, fixed_cost: 50000, profit: 250000, cash_out: 120000, cash_flow: 380000 }],
    total: { sales: 500000, tax_amount: 0, hpp: 200000, sales_without_hpp: 0, fixed_cost: 50000, profit: 250000, cash_out: 120000, cash_flow: 380000 },
  };
  const r = reportFromSummary(summary, [branch], finance);
  assert.equal(r.pengeluaran, 120000);
  assert.equal(r.selisihBersih, 250000);
  assert.equal(r.branchRows[0].expense, 120000);
  assert.equal(r.branchRows[0].net, 250000);
});
