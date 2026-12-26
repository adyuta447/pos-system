import assert from "node:assert/strict";
import { test } from "node:test";

const { mockRequest, mockBlob, MOCK_TOKEN } = await import(new URL("./mock.ts", import.meta.url));
const { demoRequest, DEMO_USERS, daysFromToday, iso } = await import(new URL("./demo.ts", import.meta.url));

const owner = DEMO_USERS.owner;
const login = (email) => mockRequest("post", "/auth/login", null, { body: { email, password: "x" } });
const admin = async () => (await login("admin@bayarin.id")).data.user;

test("login mock", async () => {
  assert.equal((await login("owner@bayarin.id")).data.access_token, MOCK_TOKEN);
  assert.equal((await admin()).role, "superadmin");
  await assert.rejects(login("siapa@x.id"), (e) => e.status === 401);
});

test("sesi tak dikenal ditolak", async () => {
  await assert.rejects(mockRequest("get", "/auth/me", null), (e) => e.status === 401);
  await assert.rejects(mockRequest("get", "/auth/me", { ...owner, id: "uuid-asli" }), (e) => e.status === 401);
});

test("cabang baru terbaca, transaksi tetap berkasir", async () => {
  await mockRequest("post", "/branches", owner, { body: { umkm_id: "umkm-demo", name: "Cabang Baru" } });
  const branches = (await mockRequest("get", "/branches", owner)).data;
  assert.ok(branches.some((b) => b.name === "Cabang Baru"));
  const txns = (await mockRequest("get", "/transactions", owner, { params: { limit: 5000 } })).data;
  assert.ok(txns.length > 0 && txns.every((t) => t.cashier_name));
});

test("admin cabang hanya melihat cabangnya", async () => {
  const rows = (await mockRequest("get", "/branches", DEMO_USERS.branch_admin)).data;
  assert.deepEqual(rows.map((b) => b.id), ["cab-kemang"]);
});

test("owner baru tidak melihat data owner lain", async () => {
  const body = { name: "Owner Baru", email: "baru@x.id", password: "rahasia123" };
  await mockRequest("post", "/admin/owners", await admin(), { body });
  const fresh = (await login("baru@x.id")).data.user;
  assert.deepEqual((await mockRequest("get", "/umkms", fresh)).data, []);
  assert.deepEqual((await mockRequest("get", "/branches", fresh)).data, []);
  assert.deepEqual((await mockRequest("get", "/transactions", fresh)).data, []);
});

test("admin cabang baru bisa login", async () => {
  const body = { name: "Admin Tunjungan", email: "tunjungan@x.id", password: "rahasia123" };
  await mockRequest("post", "/branches/cab-tunjungan/web-users", owner, { body });
  assert.equal((await login("tunjungan@x.id")).data.user.branch_id, "cab-tunjungan");
  await assert.rejects(
    mockRequest("post", "/branches/cab-tunjungan/web-users", owner, { body }),
    (e) => e.status === 422,
  );
});

test("payment hanya bisa diproses sekali", async () => {
  const su = await admin();
  const confirm = () =>
    mockRequest("patch", "/admin/subscriptions/pay-cab-tunjungan/confirm", su, { body: { expires_at: iso(daysFromToday(60)) } });
  assert.ok((await confirm()).data.license_key);
  await assert.rejects(confirm(), (e) => e.status === 409);
});

test("ajukan, tolak payment, dan lihat bukti", async () => {
  const form = new FormData();
  form.append("payment_method", "qris");
  const sent = (await mockRequest("post", "/branches/cab-dago/subscriptions", owner, { body: form })).data;
  assert.equal(sent.status, "pending");
  assert.equal((await mockBlob(`/subscriptions/${sent.id}/proof`)).type, "image/svg+xml");
  const su = await admin();
  await mockRequest("patch", `/admin/subscriptions/${sent.id}/reject`, su, { body: { notes: "buram" } });
  const pending = (await mockRequest("get", "/admin/subscriptions", su, { params: { status: "pending" } })).data;
  assert.ok(!pending.some((p) => p.id === sent.id));
});

test("endpoint tanpa data menyebut method dan path", async () => {
  await assert.rejects(mockRequest("get", "/tidak-ada", owner), /GET \/tidak-ada/);
});

test("/demo tetap menolak tulis", async () => {
  await assert.rejects(demoRequest("post", "/branches", owner), (e) => e.status === 403);
});

test("hasil baca adalah salinan, seperti JSON dari server", async () => {
  const su = await admin();
  const read = async () => (await mockRequest("get", "/admin/subscriptions", su)).data[0];
  (await read()).notes = "diubah pemanggil";
  assert.notEqual((await read()).notes, "diubah pemanggil");
});

test("hak akses: /admin hanya superadmin, cabang milik orang lain ditolak", async () => {
  const body = { name: "Owner Lain", email: "lain@x.id", password: "rahasia123" };
  await mockRequest("post", "/admin/owners", await admin(), { body });
  const other = (await login("lain@x.id")).data.user;
  const forbidden = (e) => e.status === 403;
  await assert.rejects(mockRequest("get", "/admin/subscriptions", owner), forbidden);
  await assert.rejects(mockRequest("post", "/branches/cab-kemang/web-users", other, { body }), forbidden);
  await assert.rejects(mockRequest("post", "/branches/cab-kemang/subscriptions", other, { body: new FormData() }), forbidden);
});

test("konfirmasi payment: validasi tanggal, lisensi lama tetap, default meneruskan masa aktif", async () => {
  const su = await admin();
  const sent = (await mockRequest("post", "/branches/cab-kemang/subscriptions", owner, { body: new FormData() })).data;
  const url = `/admin/subscriptions/${sent.id}`;
  const suggested = (await mockRequest("get", `${url}/default-expiry`, su)).data.expires_at;
  assert.equal(suggested, iso(daysFromToday(58)));
  for (const expires_at of ["", iso(daysFromToday(-1)), iso(daysFromToday(400))]) {
    await assert.rejects(mockRequest("patch", `${url}/confirm`, su, { body: { expires_at } }), (e) => e.status === 422);
  }
  await mockRequest("patch", `${url}/confirm`, su, { body: { expires_at: suggested } });
  const { licenses } = (await mockRequest("get", "/branches/cab-kemang/licenses", owner)).data;
  assert.equal(licenses[0].expires_at, suggested);
  assert.ok(licenses.some((l) => l.id === "lic-kemang"));
  await assert.rejects(mockRequest("get", "/admin/subscriptions/tidak-ada/default-expiry", su), (e) => e.status === 404);
});

test("detail UMKM superadmin", async () => {
  const su = await admin();
  const umkm = (await mockRequest("get", "/admin/umkms/umkm-besar", su)).data;
  assert.equal(umkm.name, "Sembako Berkah Group");
  assert.equal(umkm.owner_id, "demo-owner-2");
  assert.equal(umkm.branch_count, 25);
  await assert.rejects(mockRequest("get", "/admin/umkms/tidak-ada", su), (e) => e.status === 404);
});

test("lisensi dan pembayaran admin difilter umkm_id", async () => {
  const su = await admin();
  const lic = (await mockRequest("get", "/admin/licenses", su, { params: { umkm_id: "umkm-besar" } })).data;
  assert.equal(lic.length, 25);
  assert.ok(lic.every((l) => l.branch_id.startsWith("cab-besar-")));
  assert.ok(lic.every((l) => l.duration_days > 0 && l.created_at && l.subscription_transaction_id));
  const pay = (await mockRequest("get", "/admin/subscriptions", su, { params: { umkm_id: "umkm-besar" } })).data;
  assert.equal(pay.length, 30);
  assert.ok(pay.every((p) => p.umkm_id === "umkm-besar"));
});

test("owner demo tidak melihat UMKM besar", async () => {
  const umkms = (await demoRequest("get", "/umkms", DEMO_USERS.owner)).data;
  assert.ok(umkms.every((u) => u.id !== "umkm-besar"));
});

test("owner UMKM besar terdaftar", async () => {
  const owners = (await mockRequest("get", "/admin/owners", await admin())).data;
  assert.equal(owners.find((o) => o.id === "demo-owner-2").umkm_count, 1);
});

test("bukti memakai gambar di public/mock bila ada", async () => {
  const asked = [];
  const fakeFetch = async (url) => {
    asked.push(url);
    return url.endsWith(".png") ? new Response(new Blob(["x"], { type: "image/png" })) : new Response("", { status: 404 });
  };
  const blob = await mockBlob("/subscriptions/pay-cab-kemang/proof", fakeFetch);
  assert.equal(blob.type, "image/png");
  assert.deepEqual(asked, ["/mock/bukti-pembayaran.jpg", "/mock/bukti-pembayaran.jpeg", "/mock/bukti-pembayaran.png"]);
});

test("detail transaksi demo memuat item dan data delivery", async () => {
  const rows = (await mockRequest("get", "/transactions", owner, { params: { limit: 5000 } })).data;
  const online = rows.find((t) => t.order_type === "online");
  const detail = (await mockRequest("get", `/transactions/${online.id}`, owner)).data;
  assert.equal(detail.id, online.id);
  assert.equal(detail.receipt_no, online.receipt_no);
  assert.ok(detail.items.length > 0);
  assert.equal(detail.items.reduce((s, it) => s + it.line_total, 0), detail.subtotal);
  for (const it of detail.items) {
    assert.equal(it.line_total, it.price * it.qty);
    assert.ok(it.product_name);
    assert.ok(it.hpp === null || (typeof it.hpp === "number" && it.hpp >= 0));
  }
  assert.equal(typeof detail.delivery_fee, "number");
  assert.equal(typeof detail.delivery_fee_charged, "boolean");
  assert.ok(detail.delivery_courier);

  const offline = rows.find((t) => t.order_type !== "online");
  const offlineDetail = (await mockRequest("get", `/transactions/${offline.id}`, owner)).data;
  assert.equal(offlineDetail.delivery_fee, null);
  assert.equal(offlineDetail.delivery_fee_charged, false);
  assert.equal(offlineDetail.delivery_courier, null);
});

test("item detail demo mencakup HPP null dan HPP terisi secara deterministik", async () => {
  const rows = (await mockRequest("get", "/transactions", owner, { params: { limit: 5000 } })).data;
  const hpps = [];
  for (const t of rows.slice(0, 60)) {
    const detail = (await mockRequest("get", `/transactions/${t.id}`, owner)).data;
    for (const it of detail.items) hpps.push(it.hpp);
  }
  assert.ok(hpps.includes(null));
  assert.ok(hpps.some((h) => typeof h === "number" && h > 0));
  const first = (await mockRequest("get", `/transactions/${rows[0].id}`, owner)).data;
  const again = (await mockRequest("get", `/transactions/${rows[0].id}`, owner)).data;
  assert.deepEqual(again, first);
});

test("detail transaksi di luar scope dan id asing mengembalikan 404", async () => {
  const su = await admin();
  const all = (await mockRequest("get", "/transactions", su, { params: { limit: 5000 } })).data;
  const other = all.find((t) => t.branch_id !== "cab-kemang");
  await assert.rejects(mockRequest("get", `/transactions/${other.id}`, DEMO_USERS.branch_admin), (e) => e.status === 404);
  await assert.rejects(demoRequest("get", "/transactions/tidak-ada", owner), (e) => e.status === 404);
});

test("GET /expenses memfilter berdasarkan cabang, tanggal, dan mengembalikan meta pagination", async () => {
  const today = iso(daysFromToday(0));
  const res = await mockRequest("get", "/expenses", owner, {
    params: { from: today, to: today, branch_id: "cab-kemang", page: 1, limit: 50 },
  });
  assert.ok(Array.isArray(res.data));
  assert.ok(res.data.length > 0);
  assert.ok(res.data.every((e) => e.branch_id === "cab-kemang" && e.business_date === today));
  assert.equal(res.meta.current_page, 1);
  assert.equal(res.meta.per_page, 50);
  assert.equal(res.meta.total, res.data.length);
});
