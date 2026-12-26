import type { AdminAccount, BranchItem, CashEntry, PosTxn, PosTxnDetail, PosTxnStatus } from "../../types/pos";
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
  delivery_fee?: number | null;
  delivery_fee_charged?: boolean;
  delivery_courier?: string | null;
};

export type TxnItemDto = {
  id: string;
  product_id: string;
  product_name: string;
  price: number;
  qty: number;
  line_total: number;
  hpp: number | null;
};

export type TxnDetailDto = TxnDto & {
  items?: TxnItemDto[];
  delivery_fee: number | null;
  delivery_fee_charged: boolean;
  delivery_courier: string | null;
};

export type BranchDto = { id: string; umkm_id: string; name: string; address: string | null; phone: string | null; is_active: boolean };

export type UmkmDto = { id: string; owner_id?: string; name: string; phone: string; address: string; is_active: boolean; branch_count?: number };

export type SummaryDto = {
  from: string;
  to: string;
  period: "daily" | "monthly";
  totals: { revenue: number; transactions: number; tax_amount: number };
  payment_methods: { payment_method: string; revenue: number; transactions: number }[];
  branches: { branch_id: string; branch_name: string; revenue: number; transactions: number }[];
  series: { date: string; revenue: number; transactions: number }[];
};

export type FinanceFiguresDto = {
  sales: number;
  tax_amount: number;
  hpp: number;
  sales_without_hpp: number;
  fixed_cost: number;
  profit: number;
  cash_out: number;
  cash_flow: number;
};

export type FinanceDto = {
  from: string;
  to: string;
  period: "daily" | "monthly";
  branches: (FinanceFiguresDto & { branch_id: string; branch_name: string })[];
  total: FinanceFiguresDto;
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

export function toPosTxnDetail(dto: TxnDetailDto): PosTxnDetail {
  return {
    ...toPosTxn(dto),
    items: (dto.items ?? []).map((it) => ({
      id: it.id,
      productName: it.product_name,
      qty: it.qty,
      price: it.price,
      lineTotal: it.line_total,
      hpp: it.hpp ?? null,
    })),
    deliveryFee: dto.delivery_fee ?? null,
    deliveryFeeCharged: dto.delivery_fee_charged ?? false,
    deliveryCourier: dto.delivery_courier ?? null,
  };
}

export function toBranchItem(dto: BranchDto, umkmName: string): BranchItem {
  return {
    id: dto.id,
    name: dto.name,
    umkmName,
    umkmId: dto.umkm_id,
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

export type LicenseDto = {
  id: string;
  branch_id: string;
  license_key: string;
  status: "unused" | "active" | "expired" | "revoked" | string;
  expires_at: string | null;
  duration_days?: number;
  activated_at?: string | null;
  created_at?: string;
  /** Pembayaran langganan yang menerbitkan lisensi ini. */
  subscription_transaction_id?: string;
};

/** Status cabang di UI mengikuti lisensi: aktif → Aktif, hanya unused → Menunggu Aktivasi, lainnya Nonaktif. */
export function withLicense(branch: BranchItem, licenses: LicenseDto[]): BranchItem {
  const own = licenses.filter((l) => l.branch_id === branch.id);
  const active = own.find((l) => l.status === "active");
  const pending = own.find((l) => l.status === "unused");
  const shown = active ?? pending ?? own[0];
  const status = branch.status === "Nonaktif" ? "Nonaktif" : active ? "Aktif" : pending ? "Menunggu Aktivasi" : "Nonaktif";
  return {
    ...branch,
    status,
    licenseKey: shown?.license_key ?? "",
    licenseId: shown?.id,
    validUntil: shown?.expires_at ? formatDisplayDate(new Date(shown.expires_at)) : "",
  };
}

/** Angka Laporan Keuangan dari GET /reports/summary dan GET /reports/finance. */
export function reportFromSummary(summary: SummaryDto | null, branches: BranchItem[], finance?: FinanceDto | null) {
  const method = (m: string) => summary?.payment_methods.find((p) => p.payment_method === m)?.revenue ?? 0;
  return {
    validTxnCount: summary?.totals.transactions ?? null,
    pemasukan: summary?.totals.revenue ?? null,
    pengeluaran: finance ? finance.total.cash_out : null,
    selisihBersih: finance ? finance.total.profit : null,
    tunaiMasuk: summary ? method("cash") : null,
    qrisMasuk: summary ? method("qris") : null,
    branchRows: (summary?.branches ?? []).map((row) => {
      const fin = finance?.branches.find((b) => b.branch_id === row.branch_id);
      return {
        branch: branches.find((b) => b.id === row.branch_id) ?? {
          id: row.branch_id, name: row.branch_name, umkmName: "", city: "", adminName: "",
          status: "Aktif" as const, licenseKey: "", validUntil: "", monthlyFee: 0,
        },
        income: row.revenue,
        expense: fin ? fin.cash_out : null,
        net: fin ? fin.profit : null,
      };
    }),
  };
}

export type ReportData = ReturnType<typeof reportFromSummary>;

/** Ringkasan pajak dan metode bayar dari pengaturan cabang; null bila belum ada cabang yang dipilih. */
export function settingsInfo(
  s: Pick<SettingsDto, "tax_enabled" | "tax_name" | "tax_rate_bp" | "tax_inclusive" | "qris_image_url"> | null,
): { tax: string; methods: string } | null {
  if (!s) return null;
  const rate = (s.tax_rate_bp / 100).toLocaleString("id-ID", { maximumFractionDigits: 2 });
  const tax = s.tax_enabled ? `${s.tax_name} ${rate}%${s.tax_inclusive ? " (termasuk harga)" : ""}` : "Tidak dikenakan";
  return { tax, methods: s.qris_image_url ? "Tunai, QRIS" : "Tunai" };
}

export type OwnerDto = { id: string; name: string; email: string; is_active: boolean; umkm_count: number };

/** Owner dari `GET /admin/owners` sebagai baris tabel Manajemen Admin. */
export function toOwnerAccount(dto: OwnerDto): AdminAccount {
  return {
    id: dto.id,
    name: dto.name,
    email: dto.email,
    role: "owner",
    branchId: "all",
    branchLabel: `${dto.umkm_count} UMKM`,
    status: dto.is_active ? "Aktif" : "Nonaktif",
    // API belum mencatat waktu login terakhir.
    lastLogin: "—",
  };
}

export type BranchAdminDto = {
  id: string;
  branch_id: string;
  branch_name: string;
  umkm_id: string;
  name: string;
  email: string;
  is_active: boolean;
};

/** Admin cabang dari `GET /web-users` sebagai baris tabel Manajemen Admin milik owner. */
export function toBranchAdminAccount(dto: BranchAdminDto): AdminAccount {
  return {
    id: dto.id,
    name: dto.name,
    email: dto.email,
    role: "branch_admin",
    branchId: dto.branch_id,
    branchLabel: dto.branch_name,
    status: dto.is_active ? "Aktif" : "Nonaktif",
    lastLogin: "—",
  };
}

export type PaymentDto = {
  id: string;
  umkm_id: string;
  umkm_name?: string;
  branch_id: string;
  branch_name?: string;
  amount: number;
  payment_method: string;
  status: "pending" | "confirmed" | "rejected";
  notes: string;
  has_proof: boolean;
  created_at: string;
  license_key?: string;
  expires_at?: string;
  license_status?: string;
};

export type Payment = {
  id: string;
  umkmName: string;
  branchId: string;
  branchName: string;
  amount: number;
  method: "Transfer" | "QRIS";
  status: "Menunggu" | "Dikonfirmasi" | "Ditolak";
  notes: string;
  hasProof: boolean;
  /** "30 Nov 2026" */
  submittedAt: string;
  licenseKey: string;
  /** "30 Des 2026" atau "" */
  expiresAt: string;
  licenseRevoked: boolean;
};

const PAYMENT_STATUS = { pending: "Menunggu", confirmed: "Dikonfirmasi", rejected: "Ditolak" } as const;

/** Tanggal kalender WIB (UTC+7, tanpa DST) dari timestamp RFC3339, tidak bergantung zona browser. */
function wibDate(iso: string): string {
  const d = new Date(Date.parse(iso) + 7 * 60 * 60 * 1000);
  return formatDisplayDate(new Date(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()));
}

export function toPayment(dto: PaymentDto): Payment {
  return {
    id: dto.id,
    umkmName: dto.umkm_name ?? "",
    branchId: dto.branch_id,
    branchName: dto.branch_name ?? "",
    amount: dto.amount,
    method: dto.payment_method === "qris" ? "QRIS" : "Transfer",
    status: PAYMENT_STATUS[dto.status],
    notes: dto.notes,
    hasProof: dto.has_proof,
    submittedAt: wibDate(dto.created_at),
    licenseKey: dto.license_key ?? "",
    expiresAt: dto.expires_at ? wibDate(dto.expires_at) : "",
    licenseRevoked: dto.license_status === "revoked",
  };
}

export type ExpenseDto = {
  id: string;
  umkm_id: string;
  branch_id: string;
  branch_name: string;
  business_date: string;
  category: string;
  item: string | null;
  note: string | null;
  qty: number;
  amount: number;
  payment_source: "cash" | "non_cash";
  cost_type: "variable" | "fixed";
  is_pln_bill: boolean;
  created_at: string;
  updated_at: string;
};

export function toCashEntry(dto: ExpenseDto): CashEntry {
  const [y, m, d] = dto.business_date.split("-").map(Number);
  const itemText = dto.item?.trim();
  const itemPart = itemText ? (dto.qty > 1 ? `${itemText} (${dto.qty}x)` : itemText) : "";
  const notePart = dto.note?.trim() ?? "";
  const combinedNote = [itemPart, notePart].filter(Boolean).join(" — ") || "—";

  return {
    id: dto.id,
    branchId: dto.branch_id,
    branchName: dto.branch_name,
    category: dto.category,
    note: combinedNote,
    source: dto.payment_source === "cash" ? "Tunai (Laci)" : "Non-tunai",
    amount: dto.amount,
    date: formatDisplayDate(new Date(y, m - 1, d)),
  };
}
