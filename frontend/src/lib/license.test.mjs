import assert from "node:assert/strict";
import { test } from "node:test";

const { shortKey, daysLeft, licenseStatusLabel } = await import(new URL("./license.ts", import.meta.url));

test("kunci dipotong 4 awal dan 4 akhir", () => {
  assert.equal(shortKey("ABCD-EFGH-IJKL-MNOP"), "ABCD…MNOP");
  assert.equal(shortKey("ABCDEFGHI"), "ABCDEFGHI");
  assert.equal(shortKey(""), "");
});

test("sisa hari kalender", () => {
  const today = new Date(2026, 11, 16, 15, 0);
  assert.equal(daysLeft("2026-12-16", today), 0);
  assert.equal(daysLeft("2026-12-26", today), 10);
  assert.equal(daysLeft("2026-12-10", today), -6);
  assert.equal(daysLeft("", today), null);
});

test("label status lisensi", () => {
  assert.equal(licenseStatusLabel("unused"), "Belum dipakai");
  assert.equal(licenseStatusLabel("revoked"), "Dicabut");
});
