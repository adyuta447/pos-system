import assert from "node:assert/strict";
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";

// src/data/mock.ts sudah dihapus: tidak boleh ada impor data/mock di seluruh src.
const root = new URL("..", import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, "$1");

function files(dir) {
  return readdirSync(dir).flatMap((f) => {
    const p = join(dir, f);
    return statSync(p).isDirectory() ? files(p) : p.endsWith(".tsx") || p.endsWith(".ts") ? [p] : [];
  });
}

test("tidak ada kode yang mengimpor data/mock", () => {
  for (const file of files(root)) {
    assert.doesNotMatch(readFileSync(file, "utf8"), /from\s+["'][^"']*data\/mock(?:\.[jt]s)?["']/, file);
  }
});

test("tidak ada tanggal demo tertanam di komponen", () => {
  const components = join(root, "components");
  for (const file of files(components)) {
    assert.doesNotMatch(readFileSync(file, "utf8"), /27 Nov/, file);
  }
});
