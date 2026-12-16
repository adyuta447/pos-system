import assert from "node:assert/strict";
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";

// Halaman yang tersambung ke API tidak boleh menampilkan data dari mock.ts (hanya tipe dan formatter).
const REACHABLE = ["organisms/admins", "organisms/overview", "organisms/transactions", "organisms/system", "organisms/umkm", "organisms/layout", "molecules"];
const ALLOWED = new Set(["formatRupiah", "formatRupiahOrDash", "SALES_CATEGORIES"]);
const root = new URL(".", import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, "$1");

function files(dir) {
  return readdirSync(dir).flatMap((f) => {
    const p = join(dir, f);
    return statSync(p).isDirectory() ? files(p) : p.endsWith(".tsx") || p.endsWith(".ts") ? [p] : [];
  });
}

test("komponen yang bisa dibuka hanya mengimpor tipe/formatter dari mock.ts", () => {
  for (const file of REACHABLE.flatMap((d) => files(join(root, d)))) {
    for (const m of readFileSync(file, "utf8").matchAll(/import \{([^}]*)\} from "@\/data\/mock"/g)) {
      const values = m[1].split(",").map((s) => s.trim()).filter((s) => s && !s.startsWith("type "));
      for (const v of values) assert.ok(ALLOWED.has(v), `${file} mengimpor ${v} dari mock.ts`);
    }
  }
});

test("tidak ada tanggal demo tertanam di komponen", () => {
  for (const file of REACHABLE.flatMap((d) => files(join(root, d)))) {
    assert.doesNotMatch(readFileSync(file, "utf8"), /27 Nov/, file);
  }
});
