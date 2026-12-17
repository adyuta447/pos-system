// Backend tiruan untuk halaman /demo: data dibuat di browser supaya dashboard langsung tampil tanpa server.
import type { ApiUser } from "@/lib/session";
import { ApiError, type Envelope, type PageMeta } from "./client.ts";
import type { BranchAdminDto, BranchDto, ExpenseDto, FinanceDto, LicenseDto, PaymentDto, SettingsDto, SummaryDto, TxnDetailDto, TxnDto, TxnItemDto, UmkmDto } from "./mappers";

export const DEMO_TOKEN = "demo";
export const DEMO_BLOCKED = "Fitur ini tidak tersedia di mode demo. Daftar untuk memakainya.";

export const UMKMS: (UmkmDto & { owner_id: string })[] = [
  { id: "umkm-demo", owner_id: "demo-owner", name: "Kopi Laris Nusantara", phone: "021 555 0101", address: "Jakarta", is_active: true },
];
const UMKM = UMKMS[0];

export const BRANCHES: BranchDto[] = [
  { id: "cab-kemang", umkm_id: UMKM.id, name: "Cabang Kemang", address: "Jakarta Selatan", phone: "021 555 0102", is_active: true },
  { id: "cab-dago", umkm_id: UMKM.id, name: "Cabang Dago", address: "Bandung", phone: "022 555 0103", is_active: true },
  { id: "cab-tunjungan", umkm_id: UMKM.id, name: "Cabang Tunjungan", address: "Surabaya", phone: "031 555 0104", is_active: true },
];

export const DEMO_USERS: Record<"owner" | "branch_admin", ApiUser> = {
  owner: { id: "demo-owner", umkm_id: UMKM.id, branch_id: null, name: "Yuta Pratama", email: "owner@bayarin.id", role: "owner", is_active: true },
  branch_admin: { id: "demo-kemang", umkm_id: UMKM.id, branch_id: "cab-kemang", name: "Siti Rahmawati", email: "kemang@bayarin.id", role: "branch_admin", is_active: true },
};

export const ADMINS: BranchAdminDto[] = [
  { id: "demo-kemang", branch_id: "cab-kemang", branch_name: "Cabang Kemang", umkm_id: UMKM.id, name: "Siti Rahmawati", email: "kemang@bayarin.id", is_active: true },
  { id: "demo-dago", branch_id: "cab-dago", branch_name: "Cabang Dago", umkm_id: UMKM.id, name: "Rizky Maulana", email: "dago@bayarin.id", is_active: true },
];

export const iso = (d: Date) =>
  `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
export const daysFromToday = (n: number) => {
  const d = new Date();
  d.setHours(0, 0, 0, 0);
  d.setDate(d.getDate() + n);
  return d;
};

/** Lisensi demo 30 hari; `expiresIn` null berarti belum diaktifkan. */
function license(id: string, branchId: string, key: string, status: string, expiresIn: number | null): LicenseDto {
  const activatedIn = expiresIn === null ? null : expiresIn - 30;
  return {
    id,
    branch_id: branchId,
    license_key: key,
    status,
    expires_at: expiresIn === null ? null : iso(daysFromToday(expiresIn)),
    duration_days: 30,
    activated_at: activatedIn === null ? null : daysFromToday(activatedIn).toISOString(),
    created_at: daysFromToday((activatedIn ?? -1) - 1).toISOString(),
    subscription_transaction_id: `pay-${branchId}`,
  };
}

// Kunci contoh, bukan kunci yang bisa mengaktifkan aplikasi kasir.
export const LICENSES: LicenseDto[] = [
  license("lic-kemang", "cab-kemang", "DEMO-KMG-XXXX-0001", "active", 28),
  license("lic-dago", "cab-dago", "DEMO-DGO-XXXX-0002", "active", 12),
  license("lic-tunjungan", "cab-tunjungan", "DEMO-TJG-XXXX-0003", "unused", null),
];

export const PAYMENTS: PaymentDto[] = LICENSES.map((l, i) => ({
  id: `pay-${l.branch_id}`,
  umkm_id: UMKM.id,
  umkm_name: UMKM.name,
  branch_id: l.branch_id,
  branch_name: BRANCHES.find((b) => b.id === l.branch_id)!.name,
  amount: 30000,
  payment_method: i % 2 ? "qris" : "transfer",
  status: l.status === "unused" ? "pending" : "confirmed",
  notes: "",
  has_proof: true,
  created_at: daysFromToday(-(i + 2)).toISOString(),
  license_key: l.status === "unused" ? undefined : l.license_key,
  expires_at: l.expires_at ?? undefined,
  license_status: l.status,
}));

// UMKM dengan banyak cabang supaya pagination halaman detail superadmin terlihat.
const BIG_UMKM = { id: "umkm-besar", owner_id: "demo-owner-2", name: "Sembako Berkah Group", phone: "024 555 0200", address: "Semarang", is_active: true };
UMKMS.push(BIG_UMKM);

const CITIES = ["Semarang", "Solo", "Yogyakarta", "Magelang", "Salatiga", "Kudus", "Pati", "Tegal", "Pekalongan", "Purwokerto", "Cilacap", "Klaten", "Boyolali", "Sragen", "Wonogiri", "Rembang", "Blora", "Jepara", "Demak", "Kendal", "Batang", "Pemalang", "Brebes", "Kebumen", "Purworejo"];

const bigPayment = (id: string, branch: BranchDto, ago: number, status: PaymentDto["status"], i: number): PaymentDto => ({
  id,
  umkm_id: BIG_UMKM.id,
  umkm_name: BIG_UMKM.name,
  branch_id: branch.id,
  branch_name: branch.name,
  amount: 30000,
  payment_method: i % 2 ? "qris" : "transfer",
  status,
  notes: status === "rejected" ? "Bukti transfer tidak terbaca" : "",
  has_proof: true,
  created_at: daysFromToday(-ago).toISOString(),
});

CITIES.forEach((city, i) => {
  const n = i + 1;
  const num = String(n).padStart(2, "0");
  const branch: BranchDto = { id: `cab-besar-${num}`, umkm_id: BIG_UMKM.id, name: `Cabang ${city}`, address: city, phone: `024 555 02${num}`, is_active: true };
  BRANCHES.push(branch);
  const unused = n % 8 === 0;
  const expiresIn = unused ? null : (n % 6) * 8 - 10;
  const status = unused ? "unused" : n === 11 ? "revoked" : expiresIn! < 0 ? "expired" : "active";
  const lic = license(`lic-${branch.id}`, branch.id, `DEMO-SBK${num}-7F3A-9C2E-${String(1000 + n * 37)}`, status, expiresIn);
  LICENSES.push(lic);
  PAYMENTS.push({
    ...bigPayment(`pay-${branch.id}`, branch, n * 3, "confirmed", n),
    license_key: lic.license_key,
    expires_at: lic.expires_at ?? undefined,
    license_status: lic.status,
  });
});
// Lima pembayaran tanpa lisensi: menunggu dan ditolak.
for (let i = 0; i < 5; i++) {
  PAYMENTS.push(bigPayment(`pay-besar-lain-${i + 1}`, BRANCHES.find((b) => b.id === `cab-besar-0${i + 1}`)!, i + 1, i < 3 ? "pending" : "rejected", i));
}

/** PRNG kecil berbenih supaya data demo sama di setiap kunjungan. */
function mulberry32(seed: number) {
  return () => {
    seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const CASHIERS: Record<string, string> = { "cab-kemang": "Siti", "cab-dago": "Rizky", "cab-tunjungan": "Dewi" };

function seedOf(text: string): number {
  let h = 7;
  for (let i = 0; i < text.length; i++) h = (Math.imul(h, 31) + text.charCodeAt(i)) >>> 0;
  return h;
}

const COURIERS = ["GoSend", "GrabExpress", "ShopeeFood"];
const ITEM_PRODUCTS = [
  "Kopi Susu Gula Aren",
  "Americano Dingin",
  "Matcha Latte",
  "Croissant Mentega",
  "Roti Bakar Coklat",
  "Paket Kopi 1 Liter",
];

/** Ongkir dan kurir hanya untuk pesanan online; transaksi offline tidak punya data ongkir. */
function deliveryFor(id: string, orderType: string): Pick<TxnDetailDto, "delivery_fee" | "delivery_fee_charged" | "delivery_courier"> {
  if (orderType !== "online") return { delivery_fee: null, delivery_fee_charged: false, delivery_courier: null };
  const seed = seedOf(id);
  return {
    delivery_fee: [8000, 10000, 12000][seed % 3],
    delivery_fee_charged: seed % 2 === 0,
    delivery_courier: COURIERS[(seed >>> 3) % COURIERS.length],
  };
}

/** Item deterministik dari subtotal: total baris selalu sama dengan subtotal dan sebagian HPP null. */
function itemsFor(t: TxnDto): TxnItemDto[] {
  const units = Math.max(1, Math.round(t.subtotal / 9000));
  const seed = seedOf(t.id);
  const count = Math.min(3, units, 1 + (seed % 3));
  const parts = Array.from({ length: count }, () => 1);
  for (let i = 0; units - count - i > 0; i++) parts[(seed + i) % count] += 1;
  return parts.map((u, idx) => {
    const lineTotal = u * 9000;
    const qty = u % 2 === 0 ? 2 : 1;
    const price = lineTotal / qty;
    return {
      id: `item-${t.id}-${idx + 1}`,
      product_id: `prod-${((seed + idx) % ITEM_PRODUCTS.length) + 1}`,
      product_name: ITEM_PRODUCTS[(seed + idx * 2) % ITEM_PRODUCTS.length],
      price,
      qty,
      line_total: lineTotal,
      hpp: (seed + idx) % 5 === 0 ? null : Math.round(price * 0.55),
    };
  });
}

let txnCache: TxnDto[] | null = null;

/** Transaksi 400 hari terakhir sampai hari ini, terbaru dulu. */
function allTxns(): TxnDto[] {
  if (txnCache) return txnCache;
  const rnd = mulberry32(42);
  const list: TxnDto[] = [];
  for (let day = 400; day >= 0; day--) {
    const date = daysFromToday(-day);
    // Cabang yang dibuat lewat mode mock belum punya transaksi.
    BRANCHES.filter((b) => b.id in CASHIERS).forEach((b, bi) => {
      const count = 6 + Math.floor(rnd() * (10 + bi * 3));
      for (let n = 0; n < count; n++) {
        const subtotal = (2 + Math.floor(rnd() * 12)) * 9000;
        const tax = Math.round(subtotal * 0.1);
        const cash = rnd() < 0.55;
        const created = new Date(date);
        created.setHours(8 + Math.floor((n / count) * 13), Math.floor(rnd() * 60));
        const id = `trx-${b.id}-${day}-${n}`;
        const orderType = rnd() < 0.25 ? "online" : "dine_in";
        const delivery = deliveryFor(id, orderType);
        const total = subtotal + tax + (delivery.delivery_fee_charged ? (delivery.delivery_fee ?? 0) : 0);
        const received = cash ? Math.ceil(total / 50000) * 50000 : null;
        list.push({
          id,
          branch_id: b.id,
          branch_name: b.name,
          cashier_id: `kasir-${b.id}`,
          cashier_name: CASHIERS[b.id],
          receipt_no: `INV-${iso(date).slice(2).replaceAll("-", "")}-${String(bi + 1)}${String(n + 1).padStart(3, "0")}`,
          business_date: iso(date),
          order_type: orderType,
          payment_method: cash ? "cash" : "qris",
          subtotal,
          tax_amount: tax,
          total,
          received,
          change_amount: received === null ? null : received - total,
          status: rnd() < 0.03 ? "voided" : "completed",
          created_at: created.toISOString(),
          ...delivery,
        });
      }
    });
  }
  txnCache = list.reverse();
  return txnCache;
}

type Params = Record<string, unknown> | undefined;

/** Superadmin melihat semua; admin cabang UMKM-nya; owner UMKM miliknya. */
const ownUmkms = (user: ApiUser) =>
  UMKMS.filter((u) => user.role === "superadmin" || (user.branch_id ? u.id === user.umkm_id : u.owner_id === user.id));

export function ownBranches(user: ApiUser) {
  const umkms = new Set(ownUmkms(user).map((u) => u.id));
  return BRANCHES.filter((b) => umkms.has(b.umkm_id) && (!user.branch_id || b.id === user.branch_id));
}

const umkmDto = (u: (typeof UMKMS)[number]): UmkmDto => ({
  ...u,
  branch_count: BRANCHES.filter((b) => b.umkm_id === u.id).length,
});

/** Transaksi yang boleh dilihat pengguna demo, difilter tanggal dan cabang. */
function scopedTxns(user: ApiUser, p: Params) {
  const from = String(p?.from ?? "0000");
  const to = String(p?.to ?? "9999");
  const branch = user.branch_id ?? (p?.branch_id as string | undefined);
  const own = new Set(ownBranches(user).map((b) => b.id));
  return allTxns().filter(
    (t) => t.business_date >= from && t.business_date <= to && own.has(t.branch_id) && (!branch || t.branch_id === branch),
  );
}

function summary(user: ApiUser, p: Params): SummaryDto {
  const done = scopedTxns(user, p).filter((t) => t.status === "completed");
  const group = <K extends string>(key: (t: TxnDto) => K) => {
    const map = new Map<K, { revenue: number; transactions: number; sample: TxnDto }>();
    for (const t of done) {
      const row = map.get(key(t)) ?? { revenue: 0, transactions: 0, sample: t };
      row.revenue += t.total;
      row.transactions += 1;
      map.set(key(t), row);
    }
    return [...map.entries()];
  };
  const period = p?.period === "monthly" ? "monthly" : "daily";
  return {
    from: String(p?.from),
    to: String(p?.to),
    period,
    totals: {
      revenue: done.reduce((s, t) => s + t.total, 0),
      transactions: done.length,
      tax_amount: done.reduce((s, t) => s + t.tax_amount, 0),
    },
    payment_methods: group((t) => t.payment_method).map(([payment_method, r]) => ({ payment_method, revenue: r.revenue, transactions: r.transactions })),
    branches: group((t) => t.branch_id).map(([branch_id, r]) => ({ branch_id, branch_name: r.sample.branch_name, revenue: r.revenue, transactions: r.transactions })),
    series: group((t) => (period === "monthly" ? `${t.business_date.slice(0, 7)}-01` : t.business_date))
      .map(([date, r]) => ({ date, revenue: r.revenue, transactions: r.transactions }))
      .sort((a, b) => a.date.localeCompare(b.date)),
  };
}

function settings(branchId: string): SettingsDto {
  const b = BRANCHES.find((x) => x.id === branchId) ?? BRANCHES[0];
  const umkm = UMKMS.find((u) => u.id === b.umkm_id) ?? UMKM;
  return {
    branch_id: b.id, setup_done: true, store_name: b.name, address: b.address ?? "", phone: b.phone ?? "",
    receipt_header: umkm.name, receipt_footer: "Terima kasih atas kunjungan Anda", receipt_prefix: "INV",
    daily_reset: true, tax_enabled: true, tax_name: "PB1", tax_rate_bp: 1000, tax_inclusive: false,
  };
}

export const ok = <T>(data: T, meta?: PageMeta): Envelope<T> => ({ message: "OK", data, status: 200, meta });

/** Jawab request API untuk sesi demo. Penulisan data ditolak dengan 403 supaya UI menampilkan pesannya. */
export async function demoRequest<T>(method: string, url: string, user: ApiUser, params?: Params): Promise<Envelope<T>> {
  if (method !== "get") throw new ApiError(DEMO_BLOCKED, 403);
  const path = url.split("?")[0];
  let m: RegExpMatchArray | null;

  let data: unknown;
  if (path === "/auth/me") data = user;
  else if (path === "/umkm") data = umkmDto(ownUmkms(user)[0] ?? UMKM);
  else if (path === "/umkms") data = ownUmkms(user).map(umkmDto);
  else if (path === "/branches") data = ownBranches(user);
  else if (path === "/web-users") data = ADMINS.filter((a) => ownUmkms(user).some((u) => u.id === a.umkm_id));
  else if ((m = path.match(/^\/branches\/([^/]+)\/settings$/))) data = settings(m[1]);
  else if ((m = path.match(/^\/branches\/([^/]+)\/licenses$/))) data = { licenses: LICENSES.filter((l) => l.branch_id === m![1]) };
  else if ((m = path.match(/^\/branches\/([^/]+)\/subscriptions$/))) data = PAYMENTS.filter((p) => p.branch_id === m![1]);
  else if (path === "/reports/summary") data = summary(user, params);
  else if (path === "/reports/finance") {
    const s = summary(user, params);
    const branches = s.branches.map((b) => {
      const hpp = Math.round(b.revenue * 0.45);
      const fixedCost = 50000;
      const cashOut = Math.round(b.revenue * 0.25) + fixedCost;
      return {
        branch_id: b.branch_id,
        branch_name: b.branch_name,
        sales: b.revenue,
        tax_amount: 0,
        hpp,
        sales_without_hpp: 0,
        fixed_cost: fixedCost,
        profit: b.revenue - hpp - fixedCost,
        cash_out: cashOut,
        cash_flow: b.revenue - cashOut,
      };
    });
    const total = branches.reduce(
      (acc, b) => ({
        sales: acc.sales + b.sales,
        tax_amount: acc.tax_amount + b.tax_amount,
        hpp: acc.hpp + b.hpp,
        sales_without_hpp: acc.sales_without_hpp + b.sales_without_hpp,
        fixed_cost: acc.fixed_cost + b.fixed_cost,
        profit: acc.profit + b.profit,
        cash_out: acc.cash_out + b.cash_out,
        cash_flow: acc.cash_flow + b.cash_flow,
      }),
      { sales: 0, tax_amount: 0, hpp: 0, sales_without_hpp: 0, fixed_cost: 0, profit: 0, cash_out: 0, cash_flow: 0 },
    );
    const finance: FinanceDto = { from: s.from, to: s.to, period: s.period, branches, total };
    data = finance;
  }
  else if ((m = path.match(/^\/transactions\/([^/]+)$/))) {
    const id = decodeURIComponent(m[1]);
    const own = new Set(ownBranches(user).map((b) => b.id));
    const t = allTxns().find((x) => x.id === id && own.has(x.branch_id));
    if (!t) throw new ApiError("Transaksi tidak ditemukan.", 404);
    const detail: TxnDetailDto = {
      ...t,
      delivery_fee: t.delivery_fee ?? null,
      delivery_fee_charged: t.delivery_fee_charged ?? false,
      delivery_courier: t.delivery_courier ?? null,
      items: itemsFor(t),
    };
    data = detail;
  } else if (path === "/expenses") {
    const own = new Set(ownBranches(user).map((b) => b.id));
    const umkmId = params?.umkm_id ? String(params.umkm_id) : undefined;
    const branchId = user.role === "branch_admin" ? user.branch_id ?? undefined : params?.branch_id ? String(params.branch_id) : undefined;
    const from = params?.from ? String(params.from) : undefined;
    const to = params?.to ? String(params.to) : undefined;
    const category = params?.category ? String(params.category) : undefined;
    const paymentSource = params?.payment_source ? String(params.payment_source) : undefined;
    const costType = params?.cost_type ? String(params.cost_type) : undefined;

    const today = iso(daysFromToday(0));
    const yesterday = iso(daysFromToday(-1));
    const seed: ExpenseDto[] = [
      { id: "exp-1", umkm_id: UMKM.id, branch_id: "cab-kemang", branch_name: "Cabang Kemang", business_date: today, category: "Bahan baku", item: "Biji Kopi Arabika", note: "Restock pagi", qty: 2, amount: 240000, payment_source: "cash", cost_type: "variable", is_pln_bill: false, created_at: `${today}T08:30:00Z`, updated_at: `${today}T08:30:00Z` },
      { id: "exp-2", umkm_id: UMKM.id, branch_id: "cab-kemang", branch_name: "Cabang Kemang", business_date: today, category: "Kemasan", item: "Cup & Lid", note: null, qty: 1, amount: 95000, payment_source: "non_cash", cost_type: "variable", is_pln_bill: false, created_at: `${today}T09:15:00Z`, updated_at: `${today}T09:15:00Z` },
      { id: "exp-3", umkm_id: UMKM.id, branch_id: "cab-dago", branch_name: "Cabang Dago", business_date: today, category: "Operasional", item: null, note: "Token listrik", qty: 1, amount: 150000, payment_source: "non_cash", cost_type: "fixed", is_pln_bill: true, created_at: `${today}T10:00:00Z`, updated_at: `${today}T10:00:00Z` },
      { id: "exp-4", umkm_id: UMKM.id, branch_id: "cab-tunjungan", branch_name: "Cabang Tunjungan", business_date: yesterday, category: "Logistik", item: "Es Batu", note: "Kirim siang", qty: 3, amount: 60000, payment_source: "cash", cost_type: "variable", is_pln_bill: false, created_at: `${yesterday}T11:00:00Z`, updated_at: `${yesterday}T11:00:00Z` },
    ];

    const rows = seed.filter((e) =>
      own.has(e.branch_id) &&
      (!umkmId || e.umkm_id === umkmId) &&
      (!branchId || e.branch_id === branchId) &&
      (!from || e.business_date >= from) &&
      (!to || e.business_date <= to) &&
      (!category || e.category === category) &&
      (!paymentSource || e.payment_source === paymentSource) &&
      (!costType || e.cost_type === costType),
    );
    const limit = Number(params?.limit ?? 50);
    const page = Number(params?.page ?? 1);
    return ok(rows.slice((page - 1) * limit, page * limit) as T, {
      current_page: page, per_page: limit, total: rows.length, last_page: Math.max(1, Math.ceil(rows.length / limit)),
    });
  } else if (path === "/transactions") {
    const rows = scopedTxns(user, params);
    const limit = Number(params?.limit ?? 20);
    const page = Number(params?.page ?? 1);
    return ok(rows.slice((page - 1) * limit, page * limit) as T, {
      current_page: page, per_page: limit, total: rows.length, last_page: Math.max(1, Math.ceil(rows.length / limit)),
    });
  } else throw new ApiError(DEMO_BLOCKED, 403);

  return ok(data as T);
}
