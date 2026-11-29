import assert from "node:assert/strict";
import { test } from "node:test";

const { todayPresets } = await import(new URL("./date.ts", import.meta.url));

test("todayPresets mengikuti tanggal hari ini", () => {
  assert.deepEqual(todayPresets(new Date(2026, 11, 3)), { today: "3 Des 2026", last7: "27 Nov 2026 - 3 Des 2026" });
  assert.deepEqual(todayPresets(new Date(2026, 10, 27)), { today: "27 Nov 2026", last7: "21 - 27 Nov 2026" });
});

test("rangePresets: bulan ini, 2 bulan, dan tahun ini sampai hari ini", async () => {
  const { rangePresets } = await import(new URL("./date.ts", import.meta.url));
  assert.deepEqual(rangePresets(new Date(2026, 10, 27)), ["1 Nov - 27 Nov", "1 Okt - 27 Nov", "1 Jan - 27 Nov"]);
  assert.deepEqual(rangePresets(new Date(2027, 0, 5)), ["1 Jan - 5 Jan", "1 Des - 5 Jan", "1 Jan - 5 Jan"]);
});
