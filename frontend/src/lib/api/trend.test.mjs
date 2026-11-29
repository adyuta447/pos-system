import assert from "node:assert/strict";
import { test } from "node:test";

const { trendQuery, toLinePoints } = await import(new URL("./trend.ts", import.meta.url));
const today = new Date(2026, 10, 27); // Jumat 27 Nov 2026

test("trendQuery per rentang", () => {
  assert.deepEqual(trendQuery("Mingguan", "2026", "2024 - 2026", today), { from: "2026-11-21", to: "2026-11-27", period: "daily" });
  assert.deepEqual(trendQuery("Bulanan", "2025", "2024 - 2026", today), { from: "2025-01-01", to: "2025-12-31", period: "monthly" });
  assert.deepEqual(trendQuery("Tahunan", "2026", "2022 - 2026", today), { from: "2022-01-01", to: "2026-12-31", period: "monthly" });
});

test("Mingguan: 7 hari, hari kosong bernilai 0, nilai dalam ribuan", () => {
  const pts = toLinePoints("Mingguan", [{ date: "2026-11-27", revenue: 25000, transactions: 1 }], trendQuery("Mingguan", "2026", "", today));
  assert.equal(pts.length, 7);
  assert.equal(pts[6].value, 25);
  assert.equal(pts[6].monthLabel, "Jum");
  assert.equal(pts[0].value, 0);
});

test("Bulanan: 12 bulan", () => {
  const pts = toLinePoints("Bulanan", [{ date: "2025-03-01", revenue: 1500000, transactions: 9 }], trendQuery("Bulanan", "2025", "", today));
  assert.equal(pts.length, 12);
  assert.equal(pts[2].value, 1500);
  assert.equal(pts[2].label, "Mar 2025");
});

test("Tahunan: dijumlah per tahun", () => {
  const series = [{ date: "2024-01-01", revenue: 1000, transactions: 1 }, { date: "2024-05-01", revenue: 2000, transactions: 1 }];
  const pts = toLinePoints("Tahunan", series, trendQuery("Tahunan", "2026", "2024 - 2026", today));
  assert.deepEqual(pts.map((p) => p.label), ["2024", "2025", "2026"]);
  assert.equal(pts[0].value, 3);
});
