import {
  Activity,
  Banknote,
  Building2,
  ChartColumn,
  HandCoins,
  LayoutDashboard,
  Package,
  Receipt,
  Settings,
  ShieldCheck,
  Wallet,
  type LucideIcon,
} from "lucide-react";

export type UserRole = "superadmin" | "owner" | "branch_admin";

export type PageId =
  | "overview"
  | "transactions"
  | "incomes"
  | "expenses"
  | "reports"
  | "products"
  | "branches"
  | "users"
  | "payments"
  | "logs"
  | "settings";

export type NavItem = {
  id: PageId;
  label: string;
  icon: LucideIcon;
  roles: UserRole[];
  /** false selama backend belum punya endpoint halaman ini; disembunyikan dari semua peran. */
  available?: false;
  /** Hanya tampil saat data contoh (sesi demo atau mock API development) aktif. */
  mockOnly?: true;
};

export type NavGroup = {
  title: string;
  items: NavItem[];
};

export const NAV: NavGroup[] = [
  {
    title: "Menu Utama",
    items: [
      {
        id: "overview",
        label: "Ringkasan",
        icon: LayoutDashboard,
        roles: ["owner", "branch_admin"],
      },
      {
        id: "transactions",
        label: "Transaksi",
        icon: Banknote,
        roles: ["owner", "branch_admin"],
      },
      {
        id: "incomes",
        label: "Pemasukan",
        icon: HandCoins,
        roles: ["owner", "branch_admin"],
        available: false,
      },
      {
        id: "expenses",
        label: "Pengeluaran",
        icon: Wallet,
        roles: ["owner", "branch_admin"],
        mockOnly: true,
      },
      {
        id: "reports",
        label: "Laporan Keuangan",
        icon: ChartColumn,
        roles: ["owner", "branch_admin"],
      },
      {
        id: "products",
        label: "Produk & Stok",
        icon: Package,
        roles: ["owner", "branch_admin"],
        available: false,
      },
    ],
  },
  {
    title: "Manajemen Sistem",
    items: [
      {
        id: "users",
        label: "Pengguna",
        icon: ShieldCheck,
        roles: ["superadmin", "owner"],
      },
      {
        id: "branches",
        label: "Cabang & Lisensi",
        icon: Building2,
        roles: ["superadmin", "owner"],
      },
      {
        id: "payments",
        label: "Pembayaran Langganan",
        icon: Receipt,
        roles: ["superadmin"],
      },
      {
        id: "logs",
        label: "Log Aktivitas",
        icon: Activity,
        roles: ["superadmin"],
        available: false,
      },
      {
        id: "settings",
        label: "Pengaturan",
        icon: Settings,
        roles: ["superadmin", "owner", "branch_admin"],
      },
    ],
  },
];

export const PAGE_TITLES: Record<PageId, string> = {
  overview: "Ringkasan Penjualan",
  transactions: "Riwayat Transaksi",
  incomes: "Pemasukan di Luar Kasir",
  expenses: "Pengeluaran Variabel",
  reports: "Laporan Pemasukan dan Pengeluaran",
  products: "Produk dan Stok",
  branches: "Manajemen Cabang dan Lisensi",
  users: "Manajemen Pengguna",
  payments: "Pembayaran Langganan",
  logs: "Log Aktivitas Sistem",
  settings: "Pengaturan Sistem",
};

const NAV_ITEMS = NAV.flatMap((g) => g.items);

/** Nama halaman yang berbeda untuk superadmin, yang mengelola UMKM dan bukan cabang sendiri. */
const SUPERADMIN_NAMES: Partial<
  Record<PageId, { label: string; title: string }>
> = {
  branches: { label: "UMKM", title: "Manajemen UMKM" },
};

/** Grup navigasi beserta item yang boleh dilihat peran; grup kosong dibuang. */
export function navFor(role: UserRole, mockData = false): NavGroup[] {
  return NAV.map((group) => ({
    ...group,
    items: group.items
      .filter((item) => canAccess(role, item.id, mockData))
      .map((item) => ({
        ...item,
        label:
          (role === "superadmin" && SUPERADMIN_NAMES[item.id]?.label) ||
          item.label,
      })),
  })).filter((group) => group.items.length > 0);
}

export function pageTitle(id: PageId, role: UserRole): string {
  return (
    (role === "superadmin" && SUPERADMIN_NAMES[id]?.title) || PAGE_TITLES[id]
  );
}

/** Superadmin tidak punya data penjualan, jadi filter tanggal header tidak berpengaruh di halamannya. */
export function hasDateFilter(_id: PageId, role: UserRole): boolean {
  return role !== "superadmin";
}

/** URL halaman: Ringkasan di "/dashboard", menu lain di "/<id>". "/" milik landing page. */
export function pathFor(id: PageId): string {
  return id === "overview" ? "/dashboard" : `/${id}`;
}

const trimSlash = (pathname: string) => (pathname.length > 1 ? pathname.replace(/\/$/, "") : pathname);

/** Id UMKM dari halaman detail "/branches/<id>", selain itu null. */
export function umkmIdFromPath(pathname: string): string | null {
  return trimSlash(pathname).match(/^\/branches\/([^/]+)$/)?.[1] ?? null;
}

/** Kebalikan pathFor; path yang tidak dikenal menghasilkan null. */
export function pageIdFromPath(pathname: string): PageId | null {
  if (umkmIdFromPath(pathname)) return "branches";
  const path = trimSlash(pathname);
  return NAV_ITEMS.find((item) => pathFor(item.id) === path)?.id ?? null;
}

/** Hak akses halaman mengikuti daftar roles di NAV; halaman mockOnly butuh data contoh aktif. */
export function canAccess(role: UserRole, id: PageId, mockData = false): boolean {
  return NAV_ITEMS.some(
    (item) =>
      item.id === id &&
      item.available !== false &&
      (!item.mockOnly || mockData) &&
      item.roles.includes(role),
  );
}

/** canAccess untuk sebuah URL; detail UMKM khusus superadmin. */
export function canAccessPath(role: UserRole, pathname: string, mockData = false): boolean {
  const id = pageIdFromPath(pathname);
  if (id === null || (umkmIdFromPath(pathname) && role !== "superadmin")) return false;
  return canAccess(role, id, mockData);
}

/** Halaman awal peran: menu pertama (urutan NAV) yang boleh dibuka. */
export function homeFor(role: UserRole, mockData = false): PageId {
  const item = NAV_ITEMS.find((i) => canAccess(role, i.id, mockData));
  if (!item) throw new Error(`no page for role ${role}`);
  return item.id;
}

export const ROLE_TITLES: Record<UserRole, string> = {
  superadmin: "Superadmin Platform",
  owner: "Admin Pusat (Owner)",
  branch_admin: "Admin Cabang",
};

export function initialsOf(name: string): string {
  const words = name.trim().split(/\s+/).filter(Boolean);
  return words.length
    ? words
        .slice(0, 2)
        .map((w) => w[0].toUpperCase())
        .join("")
    : "?";
}
