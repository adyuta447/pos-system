import assert from "node:assert/strict";
import { test } from "node:test";

const { usesMockData } = await import(new URL("./mode.ts", import.meta.url));

test("usesMockData: sesi demo selalu memakai data mock", () => {
  assert.equal(usesMockData("demo", false), true);
  assert.equal(usesMockData("demo", true), true);
});

test("usesMockData: sesi mock hanya berlaku saat mock API aktif", () => {
  assert.equal(usesMockData("mock", true), true);
  assert.equal(usesMockData("mock", false), false);
  assert.equal(usesMockData("token-jwt", true), false);
  assert.equal(usesMockData(null, true), false);
  assert.equal(usesMockData(undefined, true), false);
});
