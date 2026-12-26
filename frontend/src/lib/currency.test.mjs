import assert from "node:assert/strict";
import { test } from "node:test";

const { formatRupiah, formatRupiahOrDash } = await import(new URL("./currency.ts", import.meta.url));

test("formatRupiah memakai titik ribuan dan tanda minus di depan Rp", () => {
  assert.equal(formatRupiah(0), "Rp0");
  assert.equal(formatRupiah(25000), "Rp25.000");
  assert.equal(formatRupiah(1440000), "Rp1.440.000");
  assert.equal(formatRupiah(-25000), "-Rp25.000");
  assert.equal(formatRupiah(25000.4), "Rp25.000");
});

test("formatRupiahOrDash menampilkan tanda pisah untuk null", () => {
  assert.equal(formatRupiahOrDash(null), "—");
  assert.equal(formatRupiahOrDash(432000), "Rp432.000");
});
