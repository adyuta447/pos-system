import assert from "node:assert/strict";
import { test } from "node:test";

const { todayPresets } = await import(new URL("./date.ts", import.meta.url));

test("todayPresets mengikuti tanggal hari ini", () => {
  assert.deepEqual(todayPresets(new Date(2026, 11, 3)), { today: "3 Des 2026", last7: "27 Nov 2026 - 3 Des 2026" });
  assert.deepEqual(todayPresets(new Date(2026, 10, 27)), { today: "27 Nov 2026", last7: "21 - 27 Nov 2026" });
});
