import type { UserRole } from "../config/nav";

export type BranchStatus = "Aktif" | "Menunggu Aktivasi" | "Nonaktif";

export type BranchItem = {
  id: string;
  name: string;
  umkmName: string;
  /** Id UMKM di backend; hanya ada pada data dari API. */
  umkmId?: string;
  city: string;
  adminName: string;
  status: BranchStatus;
  licenseKey: string;
  /** Id lisensi di backend; hanya ada pada data dari API. */
  licenseId?: string;
  validUntil: string;
  monthlyFee: number;
};

export type PosTxnStatus = "Selesai" | "Tertunda" | "Dibatalkan";

export type PosTxn = {
  id: string;
  receiptNo: string;
  branchId: string;
  branchName: string;
  cashier: string;
  itemsSummary: string;
  itemCount: number;
  method: "Tunai" | "QRIS";
  orderType: "Reguler" | "Online";
  status: PosTxnStatus;
  total: number;
  createdAt: string;
  date: string;
};

export type PosTxnItem = {
  id: string;
  productName: string;
  qty: number;
  price: number;
  lineTotal: number;
  hpp: number | null;
};

export type PosTxnDetail = PosTxn & {
  items: PosTxnItem[];
  deliveryFee: number | null;
  deliveryFeeCharged: boolean;
  deliveryCourier: string | null;
};

export type ExpenseSource = "Tunai (Laci)" | "Non-tunai";

/** Catatan kas manual: dipakai untuk pengeluaran dan pemasukan di luar kasir. */
export type CashEntry = {
  id: string;
  branchId: string;
  branchName: string;
  category: string;
  note: string;
  source: ExpenseSource;
  amount: number;
  date: string;
};

export type ExpenseItem = CashEntry;
export type IncomeItem = CashEntry;

export type ProductItem = {
  id: string;
  branchId: string;
  branchName: string;
  name: string;
  category: string;
  price: number;
  stock: number;
  minStock: number;
  active: boolean;
};

export type AdminAccount = {
  id: string;
  name: string;
  email: string;
  role: UserRole;
  branchId: string | "all";
  branchLabel: string;
  status: "Aktif" | "Nonaktif";
  lastLogin: string;
};

export type AuditLogItem = {
  id: string;
  timestamp: string;
  actor: string;
  roleLabel: string;
  action: string;
  target: string;
  detail: string;
};
