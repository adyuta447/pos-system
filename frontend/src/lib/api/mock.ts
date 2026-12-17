// Backend tiruan untuk NEXT_PUBLIC_API_MOCK: memakai data demo.ts dan menambah aksi tulis. Data hilang saat reload.
import type { ApiUser } from "@/lib/session";
import { ApiError, type Envelope } from "./client.ts";
import {
  ADMINS, BRANCHES, DEMO_USERS, LICENSES, PAYMENTS, UMKMS, daysFromToday, demoRequest, iso, ok, ownBranches,
} from "./demo.ts";
import type { BranchDto, LicenseDto, OwnerDto, PaymentDto } from "./mappers";

export const MOCK_TOKEN = "mock";

const user = (id: string, name: string, email: string, role: ApiUser["role"], branch?: BranchDto): ApiUser => ({
  id, name, email, role, umkm_id: branch?.umkm_id ?? null, branch_id: branch?.id ?? null, is_active: true,
});

const USERS: ApiUser[] = [
  DEMO_USERS.owner,
  DEMO_USERS.branch_admin,
  user("demo-dago", "Rizky Maulana", "dago@bayarin.id", "branch_admin", BRANCHES.find((b) => b.id === "cab-dago")),
  user("demo-owner-2", "Budi Santoso", "budi@bayarin.id", "owner"),
  user("demo-superadmin", "Superadmin", "admin@bayarin.id", "superadmin"),
];

type Body = Record<string, string | undefined>;

let seq = 0;
const newId = (prefix: string) => `${prefix}-mock-${++seq}`;

function addUser(name: string, email: string, role: ApiUser["role"], branch?: BranchDto) {
  if (USERS.some((u) => u.email === email)) throw new ApiError("Email sudah dipakai.", 422);
  const created = user(newId("user"), name, email, role, branch);
  USERS.push(created);
  return created;
}

function owners(): OwnerDto[] {
  return USERS.filter((u) => u.role === "owner").map((u) => ({
    id: u.id, name: u.name, email: u.email, is_active: u.is_active,
    umkm_count: UMKMS.filter((m) => m.owner_id === u.id).length,
  }));
}

function findBranch(id: string) {
  const branch = BRANCHES.find((b) => b.id === id);
  if (!branch) throw new ApiError("Cabang tidak ditemukan.", 404);
  return branch;
}

function findPayment(id: string) {
  const payment = PAYMENTS.find((p) => p.id === id);
  if (!payment) throw new ApiError("Pembayaran tidak ditemukan.", 404);
  return payment;
}

function pendingPayment(id: string) {
  const payment = findPayment(id);
  if (payment.status !== "pending") throw new ApiError("Pembayaran sudah diproses.", 409);
  return payment;
}

/** Data hasil tulis, atau undefined bila path tidak dikenal. */
function write(path: string, actor: ApiUser, body: unknown): unknown {
  const b = (body ?? {}) as Body;
  let m: RegExpMatchArray | null;

  if (path === "/umkms") {
    const umkm = { id: newId("umkm"), owner_id: actor.id, name: b.name ?? "", phone: b.phone ?? "", address: b.address ?? "", is_active: true };
    UMKMS.push(umkm);
    return umkm;
  }
  if (path === "/branches") {
    const branch: BranchDto = { id: newId("cab"), umkm_id: b.umkm_id ?? "", name: b.name ?? "", address: b.address ?? null, phone: b.phone ?? null, is_active: true };
    BRANCHES.push(branch);
    return branch;
  }
  if ((m = path.match(/^\/branches\/([^/]+)\/web-users$/))) {
    const branch = findBranch(m[1]);
    const created = addUser(b.name ?? "", b.email ?? "", "branch_admin", branch);
    ADMINS.push({ id: created.id, branch_id: branch.id, branch_name: branch.name, umkm_id: branch.umkm_id, name: created.name, email: created.email, is_active: true });
    return { id: created.id };
  }
  if (path === "/admin/owners") {
    const created = addUser(b.name ?? "", b.email ?? "", "owner");
    return owners().find((o) => o.id === created.id);
  }
  if ((m = path.match(/^\/admin\/licenses\/([^/]+)\/revoke$/))) {
    const license = LICENSES.find((l) => l.id === m![1]);
    if (!license) throw new ApiError("Lisensi tidak ditemukan.", 404);
    license.status = "revoked";
    for (const p of PAYMENTS) if (p.license_key === license.license_key) p.license_status = "revoked";
    return null;
  }
  if ((m = path.match(/^\/branches\/([^/]+)\/subscriptions$/))) {
    const branch = findBranch(m[1]);
    const form = body as FormData;
    const payment: PaymentDto = {
      id: newId("pay"), umkm_id: branch.umkm_id, umkm_name: UMKMS.find((u) => u.id === branch.umkm_id)?.name,
      branch_id: branch.id, branch_name: branch.name, amount: 30000,
      payment_method: String(form.get("payment_method")), status: "pending", notes: String(form.get("notes") ?? ""),
      has_proof: true, created_at: new Date().toISOString(),
    };
    PAYMENTS.unshift(payment);
    return payment;
  }
  if ((m = path.match(/^\/admin\/subscriptions\/([^/]+)\/confirm$/))) {
    const payment = pendingPayment(m[1]);
    const expires = b.expires_at ?? "";
    if (!expires || expires < iso(daysFromToday(0)) || expires > iso(daysFromToday(366))) {
      throw new ApiError("Tanggal berakhir harus antara hari ini dan 366 hari ke depan.", 422);
    }
    const license: LicenseDto = {
      id: newId("lic"), branch_id: payment.branch_id, license_key: newId("DEMO-KEY").toUpperCase(),
      status: "active", expires_at: expires,
      duration_days: Math.round((Date.parse(expires) - Date.parse(iso(daysFromToday(0)))) / 86_400_000),
      activated_at: new Date().toISOString(), created_at: new Date().toISOString(),
      subscription_transaction_id: payment.id,
    };
    // Terbaru di depan: UI memakai lisensi aktif pertama.
    LICENSES.unshift(license);
    Object.assign(payment, {
      status: "confirmed", notes: b.notes ?? payment.notes, license_key: license.license_key,
      expires_at: expires, license_status: license.status,
    });
    return license;
  }
  if ((m = path.match(/^\/admin\/subscriptions\/([^/]+)\/reject$/))) {
    Object.assign(pendingPayment(m[1]), { status: "rejected", notes: b.notes ?? "" });
    return null;
  }
  return undefined;
}

/** Data baca khusus superadmin, atau undefined bila diteruskan ke demoRequest. */
function adminRead(path: string, params?: Record<string, unknown>): unknown {
  let m: RegExpMatchArray | null;
  if (path === "/admin/owners") return owners();
  if (path === "/admin/umkms") return UMKMS;
  if ((m = path.match(/^\/admin\/umkms\/([^/]+)\/branches$/))) return BRANCHES.filter((b) => b.umkm_id === m![1]);
  if ((m = path.match(/^\/admin\/umkms\/([^/]+)$/))) {
    const umkm = UMKMS.find((u) => u.id === m![1]);
    if (!umkm) throw new ApiError("UMKM tidak ditemukan.", 404);
    return { ...umkm, branch_count: BRANCHES.filter((b) => b.umkm_id === umkm.id).length };
  }
  if (path === "/admin/licenses") {
    const umkmOf = new Map(BRANCHES.map((b) => [b.id, b.umkm_id]));
    return LICENSES.filter(
      (l) => (!params?.umkm_id || umkmOf.get(l.branch_id) === params.umkm_id) && (!params?.branch_id || l.branch_id === params.branch_id),
    );
  }
  if (path === "/admin/subscriptions") {
    return PAYMENTS.filter((p) => (!params?.status || p.status === params.status) && (!params?.umkm_id || p.umkm_id === params.umkm_id));
  }
  if ((m = path.match(/^\/admin\/subscriptions\/([^/]+)\/default-expiry$/))) {
    const { branch_id } = findPayment(m[1]);
    // Perpanjangan dihitung dari yang paling akhir: hari ini atau masa aktif berjalan.
    const from = LICENSES.filter((l) => l.branch_id === branch_id && l.status === "active")
      .reduce((max, l) => (l.expires_at && l.expires_at > max ? l.expires_at : max), iso(daysFromToday(0)));
    const next = new Date(`${from}T00:00:00`);
    next.setDate(next.getDate() + 30);
    return { expires_at: iso(next) };
  }
  return undefined;
}

/** Salinan, supaya pemanggil tidak berbagi objek dengan penyimpanan, sama seperti respons JSON. */
export async function mockRequest<T>(...args: Parameters<typeof handle>): Promise<Envelope<T>> {
  return structuredClone(await handle<T>(...args));
}

async function handle<T>(
  method: string,
  url: string,
  actor: ApiUser | null,
  opts: { params?: Record<string, unknown>; body?: unknown } = {},
): Promise<Envelope<T>> {
  const path = url.split("?")[0];
  const missing = () => new ApiError(`Belum ada data mock untuk ${method.toUpperCase()} ${path}`, 404);

  if (path === "/auth/login") {
    const { email, password } = opts.body as Body;
    const found = USERS.find((u) => u.email === email);
    if (!found || !password) throw new ApiError("Email atau kata sandi salah.", 401);
    return ok({ access_token: MOCK_TOKEN, user: found } as T);
  }
  if (!actor || !USERS.some((u) => u.id === actor.id)) throw new ApiError("Sesi tidak berlaku.", 401);

  if (path.startsWith("/admin/") && actor.role !== "superadmin") throw new ApiError("Tidak diizinkan.", 403);
  // Cabang yang bukan milik pengguna tidak boleh dibaca atau diubah.
  const branchId = path.match(/^\/branches\/([^/]+)\//)?.[1];
  if (branchId && !ownBranches(actor).some((b) => b.id === branchId)) throw new ApiError("Tidak diizinkan.", 403);

  const data = method === "get" ? adminRead(path, opts.params) : write(path, actor, opts.body);
  if (data !== undefined) return ok(data as T);
  if (method !== "get") throw missing();

  try {
    return await demoRequest<T>(method, url, actor, opts.params);
  } catch (err) {
    throw err instanceof ApiError && err.status === 403 ? missing() : err;
  }
}

/** Gambar bukti contoh: taruh file di frontend/public/mock/ dengan salah satu nama ini. */
const PROOF_FILES = ["jpg", "jpeg", "png", "webp"].map((ext) => `/mock/bukti-pembayaran.${ext}`);

/** Bukti pembayaran mock: file di public/mock bila ada, selain itu gambar pengganti. */
export async function mockBlob(url: string, fetchFile: typeof fetch = (u) => fetch(u)): Promise<Blob> {
  if (!/^\/subscriptions\/[^/]+\/proof$/.test(url)) throw new ApiError(`Belum ada data mock untuk GET ${url}`, 404);
  for (const file of PROOF_FILES) {
    try {
      const res = await fetchFile(file);
      const blob = res.ok ? await res.blob() : null;
      if (blob?.type.startsWith("image/")) return blob;
    } catch {
      // Di luar browser (test) path relatif tidak bisa di-fetch: pakai gambar pengganti.
    }
  }
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="320" height="200"><rect width="100%" height="100%" fill="#eee"/><text x="50%" y="50%" text-anchor="middle" font-family="sans-serif">Bukti transfer (mock)</text></svg>`;
  return new Blob([svg], { type: "image/svg+xml" });
}
