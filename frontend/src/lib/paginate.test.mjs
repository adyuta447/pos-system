import assert from "node:assert/strict";
import { test } from "node:test";

const { paginate, pageList } = await import(new URL("./paginate.ts", import.meta.url));
const rows = Array.from({ length: 25 }, (_, i) => i + 1);

test("halaman penuh dan sisa", () => {
  assert.deepEqual(paginate(rows, 1).items, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
  assert.deepEqual(paginate(rows, 3).items, [21, 22, 23, 24, 25]);
  assert.equal(paginate(rows, 1).totalPages, 3);
});

test("page dijepit ke rentang yang ada", () => {
  assert.equal(paginate(rows, 9).page, 3);
  assert.equal(paginate(rows, 0).page, 1);
});

test("data kosong tetap satu halaman", () => {
  assert.deepEqual(paginate([], 1), { items: [], page: 1, totalPages: 1 });
});

test("nomor halaman diringkas", () => {
  assert.deepEqual(pageList(1, 1), [1]);
  assert.deepEqual(pageList(3, 7), [1, 2, 3, 4, 5, 6, 7]);
  assert.deepEqual(pageList(1, 50), [1, 2, 3, 4, 5, "…", 50]);
  assert.deepEqual(pageList(4, 50), [1, 2, 3, 4, 5, "…", 50]);
  assert.deepEqual(pageList(25, 50), [1, "…", 24, 25, 26, "…", 50]);
  assert.deepEqual(pageList(47, 50), [1, "…", 46, 47, 48, 49, 50]);
  assert.deepEqual(pageList(50, 50), [1, "…", 46, 47, 48, 49, 50]);
});
