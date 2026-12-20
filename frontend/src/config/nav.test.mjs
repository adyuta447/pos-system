import assert from "node:assert/strict";
import { test } from "node:test";

const { NAV, navFor, pageTitle, pathFor, pageIdFromPath, canAccess, homeFor, umkmIdFromPath, canAccessPath, hasDateFilter } = await import(new URL("./nav.ts", import.meta.url));

test("pathFor maps overview to /dashboard and others to /<id>", () => {
  assert.equal(pathFor("overview"), "/dashboard");
  assert.equal(pageIdFromPath("/"), null);
  assert.equal(pathFor("users"), "/users");
  assert.equal(pathFor("transactions"), "/transactions");
});

test("pageIdFromPath inverts pathFor for every NAV item", () => {
  for (const id of NAV.flatMap((g) => g.items.map((i) => i.id))) assert.equal(pageIdFromPath(pathFor(id)), id);
  assert.equal(pageIdFromPath("/users/"), "users");
  assert.equal(pageIdFromPath("/admins"), null);
  assert.equal(pageIdFromPath("/nope"), null);
});

test("canAccess follows NAV roles", () => {
  assert.equal(canAccess("superadmin", "overview"), false);
  assert.equal(canAccess("superadmin", "branches"), true);
  assert.equal(canAccess("owner", "logs"), false);
  assert.equal(canAccess("branch_admin", "branches"), false);
  assert.equal(canAccess("branch_admin", "settings"), true);
});

test("homeFor is reachable for every role (no redirect loop)", () => {
  assert.equal(homeFor("superadmin"), "users");
  assert.equal(homeFor("owner"), "overview");
  assert.equal(homeFor("branch_admin"), "overview");
  for (const role of ["superadmin", "owner", "branch_admin"]) assert.equal(canAccess(role, homeFor(role)), true);
});

test("halaman tanpa API tidak bisa dibuka siapa pun", () => {
  for (const role of ["superadmin", "owner", "branch_admin"]) {
    for (const id of ["incomes", "expenses", "products", "logs"]) assert.equal(canAccess(role, id), false, `${role} ${id}`);
  }
  assert.equal(canAccess("owner", "transactions"), true);
  assert.equal(canAccess("branch_admin", "reports"), true);
  assert.equal(canAccess("superadmin", "users"), true);
  assert.equal(canAccess("owner", "users"), true);
});

test("halaman expenses hanya terbuka saat data mock aktif", () => {
  assert.equal(canAccess("owner", "expenses"), false);
  assert.equal(canAccess("owner", "expenses", true), true);
  assert.equal(canAccess("branch_admin", "expenses", true), true);
  assert.equal(canAccess("superadmin", "expenses", true), false);
  assert.equal(canAccessPath("owner", "/expenses"), false);
  assert.equal(canAccessPath("owner", "/expenses", true), true);
  assert.ok(navFor("owner", true).flatMap((g) => g.items).some((i) => i.id === "expenses"));
  assert.equal(navFor("owner").flatMap((g) => g.items).some((i) => i.id === "expenses"), false);
});

test("initialsOf mengambil dua huruf awal nama", async () => {
  const { initialsOf } = await import(new URL("./nav.ts", import.meta.url));
  assert.equal(initialsOf("Budi Owner"), "BO");
  assert.equal(initialsOf("siti"), "S");
  assert.equal(initialsOf("Andi Budi Citra"), "AB");
  assert.equal(initialsOf("  "), "?");
});

test("halaman payments hanya untuk superadmin", () => {
  assert.equal(canAccess("superadmin", "payments"), true);
  assert.equal(canAccess("owner", "payments"), false);
  assert.equal(canAccess("branch_admin", "payments"), false);
  assert.equal(pathFor("payments"), "/payments");
  assert.equal(homeFor("superadmin"), "users");
});

test("menu branches bernama UMKM hanya untuk superadmin", () => {
  assert.deepEqual(navFor("superadmin").flatMap((g) => g.items).find((i) => i.id === "branches").label, "UMKM");
  assert.equal(navFor("owner").flatMap((g) => g.items).find((i) => i.id === "branches").label, "Cabang & Lisensi");
  assert.equal(pageTitle("branches", "superadmin"), "Manajemen UMKM");
  assert.equal(pageTitle("branches", "owner"), "Manajemen Cabang dan Lisensi");
});

test("detail UMKM dipetakan ke halaman branches, hanya superadmin", () => {
  assert.equal(pageIdFromPath("/branches/umkm-besar"), "branches");
  assert.equal(umkmIdFromPath("/branches/umkm-besar"), "umkm-besar");
  assert.equal(umkmIdFromPath("/branches"), null);
  assert.equal(pageIdFromPath("/branches/a/b"), null);
  assert.equal(canAccessPath("superadmin", "/branches/umkm-besar"), true);
  assert.equal(canAccessPath("owner", "/branches/umkm-besar"), false);
  assert.equal(canAccessPath("owner", "/branches"), true);
});

test("superadmin tidak punya filter tanggal di halaman mana pun", () => {
  for (const id of ["users", "branches", "payments", "settings"]) assert.equal(hasDateFilter(id, "superadmin"), false);
  assert.equal(hasDateFilter("overview", "owner"), true);
});
