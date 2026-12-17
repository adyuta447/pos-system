import assert from "node:assert/strict";
import { test } from "node:test";

const { parseSession } = await import(new URL("./session.ts", import.meta.url));

const user = { id: "u-1", umkm_id: "m-1", branch_id: null, name: "Budi", email: "b@x.id", role: "owner", is_active: true };

test("sesi lengkap dibaca", () => {
  assert.deepEqual(parseSession(JSON.stringify({ accessToken: "t", user })), { accessToken: "t", user });
});

test("sesi lama tanpa token dibuang", () => {
  assert.equal(parseSession(JSON.stringify({ email: "owner@bayarin.id", role: "owner" })), null);
});

test("JSON rusak dan kosong menghasilkan null", () => {
  assert.equal(parseSession("{nope"), null);
  assert.equal(parseSession(null), null);
});
