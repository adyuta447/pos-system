import assert from "node:assert/strict";
import { test } from "node:test";

const { toPosTxn, toBranchItem, txnStatusParam, txnMethodParam } = await import(new URL("./mappers.ts", import.meta.url));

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
