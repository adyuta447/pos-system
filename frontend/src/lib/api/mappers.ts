import type { BranchItem, PosTxn, PosTxnStatus } from "../../data/mock";
import { formatDisplayDate } from "../date.ts";

export type TxnDto = {
  id: string;
  branch_id: string;
  branch_name: string;
  cashier_id: string;
  cashier_name: string;
  receipt_no: string;
  business_date: string;
  order_type: string;
  payment_method: string;
  subtotal: number;
  tax_amount: number;
  total: number;
  received: number | null;
  change_amount: number | null;
  status: string;
  created_at: string;
};

export type BranchDto = { id: string; umkm_id: string; name: string; address: string | null; phone: string | null; is_active: boolean };

export type UmkmDto = { id: string; name: string; phone: string; address: string; is_active: boolean; branch_count?: number };

export type SummaryDto = {
  from: string;
  to: string;
  period: "daily" | "monthly";
  totals: { revenue: number; transactions: number; tax_amount: number };
  payment_methods: { payment_method: string; revenue: number; transactions: number }[];
  branches: { branch_id: string; branch_name: string; revenue: number; transactions: number }[];
  series: { date: string; revenue: number; transactions: number }[];
};

export type SettingsDto = {
  branch_id: string;
  setup_done: boolean;
  store_name: string;
  address: string;
  phone: string;
  receipt_header: string;
  receipt_footer: string;
  logo_url?: string;
  qris_image_url?: string;
  receipt_prefix: string;
  daily_reset: boolean;
  tax_enabled: boolean;
  tax_name: string;
  tax_rate_bp: number;
  tax_inclusive: boolean;
};

const STATUS: Record<string, PosTxnStatus> = { completed: "Selesai", voided: "Dibatalkan" };

export function toPosTxn(dto: TxnDto): PosTxn {
  const [y, m, d] = dto.business_date.split("-").map(Number);
  const created = new Date(dto.created_at);
  return {
    id: dto.id,
    receiptNo: dto.receipt_no,
    branchId: dto.branch_id,
    branchName: dto.branch_name,
    cashier: dto.cashier_name || "—",
    // shortcut: list transaksi tidak memuat item; ringkasan item baru ada di detail.
    itemsSummary: "",
    itemCount: 0,
    method: dto.payment_method === "qris" ? "QRIS" : "Tunai",
    orderType: /online/i.test(dto.order_type) ? "Online" : "Reguler",
    status: STATUS[dto.status] ?? "Tertunda",
    total: dto.total,
    createdAt: `${String(created.getHours()).padStart(2, "0")}:${String(created.getMinutes()).padStart(2, "0")}`,
    date: formatDisplayDate(new Date(y, m - 1, d)),
  };
}

export function toBranchItem(dto: BranchDto, umkmName: string): BranchItem {
  return {
    id: dto.id,
    name: dto.name,
    umkmName,
    city: dto.address ?? "",
    adminName: "",
    status: dto.is_active ? "Aktif" : "Nonaktif",
    licenseKey: "",
    validUntil: "",
    monthlyFee: 0,
  };
}

/** Nilai filter UI ke query API; "Semua" (atau nilai lain) berarti tanpa filter. */
export function txnStatusParam(status: string): string | undefined {
  return { Selesai: "completed", Dibatalkan: "voided" }[status];
}

export function txnMethodParam(method: string): string | undefined {
  return { Tunai: "cash", QRIS: "qris" }[method];
}
