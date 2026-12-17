import assert from "node:assert/strict";
import { test } from "node:test";

const { periodRange } = await import(new URL("./period.ts", import.meta.url));

test("Harian: hari itu saja", () => {
  assert.deepEqual(periodRange("Harian", "27 Nov 2026"), { from: "2026-11-27", to: "2026-11-27", period: "daily" });
});

test("Mingguan: Senin sampai Minggu", () => {
  // 27 Nov 2026 adalah Jumat.
  assert.deepEqual(periodRange("Mingguan", "27 Nov 2026"), { from: "2026-11-23", to: "2026-11-29", period: "daily" });
});

test("Bulanan: akhir bulan kabisat dan 31 hari", () => {
  assert.deepEqual(periodRange("Bulanan", "15 Feb 2028"), { from: "2028-02-01", to: "2028-02-29", period: "daily" });
  assert.deepEqual(periodRange("Bulanan", "31 Jan 2026"), { from: "2026-01-01", to: "2026-01-31", period: "daily" });
});

test("rentang tanggal dari pemilih tanggal", () => {
  assert.deepEqual(periodRange("Harian", "1 - 7 Des 2026"), { from: "2026-12-01", to: "2026-12-07", period: "daily" });
});

test("tanggal tak terbaca jatuh ke hari ini", () => {
  const r = periodRange("Harian", "???");
  assert.match(r.from, /^\d{4}-\d{2}-\d{2}$/);
  assert.equal(r.from, r.to);
});

test("Semua Tanggal: dari 2000-01-01 sampai hari ini", () => {
  const r = periodRange("Bulanan", "Semua Tanggal");
  assert.equal(r.from, "2000-01-01");
  assert.equal(r.to, periodRange("Harian", "???").to);
});
