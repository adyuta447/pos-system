import assert from "node:assert/strict";
import { test } from "node:test";

const { initialFocus, FOCUSABLE } = await import(new URL("./focus.ts", import.meta.url));

/** Panel tiruan: hanya selector yang terdaftar yang "ditemukan". */
const panel = (found) => ({ querySelector: (selector) => found[selector] ?? null });
const FIELD = "input, select, textarea, button[aria-haspopup]";

test("data-autofocus didahulukan, lalu field, lalu tombol pertama", () => {
  assert.equal(initialFocus(panel({ "[data-autofocus]": "batal", [FIELD]: "input", [FOCUSABLE]: "tutup" })), "batal");
  assert.equal(initialFocus(panel({ [FIELD]: "input", [FOCUSABLE]: "tutup" })), "input");
  assert.equal(initialFocus(panel({ [FOCUSABLE]: "tutup" })), "tutup");
  assert.equal(initialFocus(panel({})), null);
});
