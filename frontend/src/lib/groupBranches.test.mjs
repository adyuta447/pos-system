import assert from "node:assert/strict";
import { test } from "node:test";

const { groupBranchesByUmkm, umkmRows } = await import(new URL("./groupBranches.ts", import.meta.url));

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

test("baris UMKM superadmin dibedakan lewat id, bukan nama", () => {
  const owner = { name: "Budi", email: "budi@x.id" };
  const umkms = [{ id: "u1", name: "Toko Berkah", phone: "021", owner }, { id: "u2", name: "Toko Berkah" }, { id: "u3", name: "Kosong" }];
  const branches = [{ umkmId: "u1", status: "Aktif" }, { umkmId: "u2", status: "Nonaktif" }, { umkmId: "u2", status: "Aktif" }];
  assert.deepEqual(umkmRows(umkms, branches), [
    { id: "u1", name: "Toko Berkah", phone: "021", owner, branchCount: 1, activeCount: 1 },
    { id: "u2", name: "Toko Berkah", phone: "", owner: null, branchCount: 2, activeCount: 1 },
    { id: "u3", name: "Kosong", phone: "", owner: null, branchCount: 0, activeCount: 0 },
  ]);
});
