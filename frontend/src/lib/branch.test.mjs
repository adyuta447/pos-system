import assert from "node:assert/strict";
import { test } from "node:test";

const { umkmOfBranch } = await import(new URL("./branch.ts", import.meta.url));

const branches = [
  { id: "cab-kemang", umkmName: "Kopi Laris Nusantara" },
  { id: "cab-depok", umkmName: "Warung Sambal Jaya" },
];

test("umkmOfBranch mencari nama UMKM dari daftar cabang berdasarkan branchId", () => {
  assert.equal(umkmOfBranch("cab-kemang", branches), "Kopi Laris Nusantara");
  assert.equal(umkmOfBranch("cab-depok", branches), "Warung Sambal Jaya");
});

test("umkmOfBranch mengembalikan tanda pisah bila cabang tidak ditemukan", () => {
  assert.equal(umkmOfBranch("cab-asing", branches), "-");
  assert.equal(umkmOfBranch("cab-kemang", []), "-");
});
