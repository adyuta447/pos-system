import assert from "node:assert/strict";
import { test } from "node:test";

const { groupBranchesByUmkm } = await import(new URL("./groupBranches.ts", import.meta.url));

const b = (id, umkmName, status) => ({ id, umkmName, status, name: id, city: "", adminName: "", licenseKey: "", validUntil: "", monthlyFee: 0 });

test("groups branches by UMKM in first-seen order with status counts", () => {
  const groups = groupBranchesByUmkm([b("a", "Kopi", "Aktif"), b("b", "Sambal", "Menunggu Aktivasi"), b("c", "Kopi", "Nonaktif")]);
  assert.deepEqual(groups.map((g) => [g.umkmName, g.branches.map((x) => x.id), g.activeCount]), [
    ["Kopi", ["a", "c"], 1],
    ["Sambal", ["b"], 0],
  ]);
});

test("empty input gives no groups", () => {
  assert.deepEqual(groupBranchesByUmkm([]), []);
});

test("UMKM tanpa cabang tetap jadi grup kosong", () => {
  const groups = groupBranchesByUmkm([b("a", "Kopi", "Aktif")], ["Kopi", "Toko Baru"]);
  assert.deepEqual(groups.map((g) => [g.umkmName, g.branches.length, g.activeCount]), [
    ["Kopi", 1, 1],
    ["Toko Baru", 0, 0],
  ]);
});
