import assert from "node:assert/strict";
import { test } from "node:test";

const { filterPayments } = await import(new URL("./paymentFilter.ts", import.meta.url));

const rows = [
  { id: "a", status: "Menunggu", submittedAt: "1 Des 2026" },
  { id: "b", status: "Dikonfirmasi", submittedAt: "10 Des 2026" },
  { id: "c", status: "Dikonfirmasi", submittedAt: "20 Nov 2026" },
];
const ids = (status, date) => filterPayments(rows, { status, date }).map((p) => p.id);

test("tanpa filter semua lolos", () => assert.deepEqual(ids("Semua", "Semua Tanggal"), ["a", "b", "c"]));
test("filter status", () => assert.deepEqual(ids("Dikonfirmasi", "Semua Tanggal"), ["b", "c"]));
test("filter satu tanggal dan rentang", () => {
  assert.deepEqual(ids("Semua", "10 Des 2026"), ["b"]);
  assert.deepEqual(ids("Semua", "1 - 10 Des 2026"), ["a", "b"]);
});
test("status dan tanggal digabung", () => assert.deepEqual(ids("Menunggu", "10 Des 2026"), []));
