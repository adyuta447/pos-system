import { get, getBlob, send, upload, type PageMeta } from "./index";
import type { BranchAdminDto, BranchDto, ExpenseDto, FinanceDto, LicenseDto, OwnerDto, PaymentDto, SettingsDto, SummaryDto, TxnDetailDto, TxnDto, UmkmDto } from "./mappers";
import type { ApiRange } from "./period";

export const UNAVAILABLE = "Fitur ini belum tersedia";

// shortcut: alert bawaan browser, ganti dengan toast bila proyek sudah punya komponennya.
export const notifyUnavailable = () => window.alert(UNAVAILABLE);

export type TxnQuery = ApiRange & { page: number; limit: number; branch_id?: string; umkm_id?: string };
export type ExpenseQuery = ApiRange & { page: number; limit: number; branch_id?: string; umkm_id?: string };

/** Khusus admin cabang; owner memakai listMyUmkms. */
export const getMyUmkm = async () => (await get<UmkmDto>("/umkm")).data;
export const listMyUmkms = async () => (await get<UmkmDto[]>("/umkms")).data;
export const createUmkm = async (body: { name: string; phone?: string; address?: string }) =>
  (await send<UmkmDto>("post", "/umkms", body)).data;
export const createBranch = async (body: { umkm_id: string; name: string; address?: string; phone?: string }) =>
  (await send<BranchDto>("post", "/branches", body)).data;
export const listBranchAdmins = async () => (await get<BranchAdminDto[]>("/web-users")).data;
export const createBranchAdmin = async (branchId: string, body: { name: string; email: string; password: string }) =>
  (await send<{ id: string }>("post", `/branches/${branchId}/web-users`, body)).data;
export const listOwners = async () => (await get<OwnerDto[]>("/admin/owners")).data;
export const createOwner = async (body: { name: string; email: string; password: string }) =>
  (await send<OwnerDto>("post", "/admin/owners", body)).data;
export const listBranches = async () => (await get<BranchDto[]>("/branches")).data;
export const listUmkms = async () => (await get<UmkmDto[]>("/admin/umkms")).data;
export const listUmkmBranches = async (umkmId: string) => (await get<BranchDto[]>(`/admin/umkms/${umkmId}/branches`)).data;
export const getUmkm = async (id: string) => (await get<UmkmDto>(`/admin/umkms/${id}`)).data;
export const getSettings = async (branchId: string) => (await get<SettingsDto>(`/branches/${branchId}/settings`)).data;
export const listAllLicenses = async (q?: { umkm_id?: string }) => (await get<LicenseDto[]>("/admin/licenses", q)).data;
export const listBranchLicenses = async (branchId: string) =>
  (await get<{ licenses: LicenseDto[] }>(`/branches/${branchId}/licenses`)).data.licenses;
export const revokeLicense = (licenseId: string) => send<null>("patch", `/admin/licenses/${licenseId}/revoke`);

export async function listTransactions(q: TxnQuery): Promise<{ items: TxnDto[]; meta: PageMeta }> {
  const { page, limit, branch_id, umkm_id, from, to } = q;
  const res = await get<TxnDto[]>("/transactions", { page, limit, branch_id, umkm_id, from, to });
  return { items: res.data, meta: res.meta ?? { current_page: 1, per_page: q.limit, total: res.data.length, last_page: 1 } };
}

export const getTransaction = async (id: string) => (await get<TxnDetailDto>(`/transactions/${id}`)).data;

export async function listExpenses(q: ExpenseQuery): Promise<{ items: ExpenseDto[]; meta: PageMeta }> {
  const { page, limit, branch_id, umkm_id, from, to } = q;
  const res = await get<ExpenseDto[]>("/expenses", { page, limit, branch_id, umkm_id, from, to });
  return { items: res.data, meta: res.meta ?? { current_page: 1, per_page: q.limit, total: res.data.length, last_page: 1 } };
}

export async function getSummary(q: ApiRange & { branch_id?: string; umkm_id?: string }): Promise<SummaryDto> {
  return (await get<SummaryDto>("/reports/summary", q)).data;
}

export async function getFinance(q: ApiRange & { branch_id?: string; umkm_id?: string }): Promise<FinanceDto> {
  return (await get<FinanceDto>("/reports/finance", q)).data;
}

export async function submitPayment(branchId: string, p: { method: "transfer" | "qris"; proof: File; notes?: string }) {
  const form = new FormData();
  form.append("proof", p.proof);
  form.append("payment_method", p.method);
  if (p.notes) form.append("notes", p.notes);
  return (await upload<PaymentDto>(`/branches/${branchId}/subscriptions`, form)).data;
}
export const listBranchPayments = async (branchId: string) =>
  (await get<PaymentDto[]>(`/branches/${branchId}/subscriptions`)).data;
export const listAdminPayments = async (status?: "pending" | "confirmed" | "rejected", q?: { umkm_id?: string }) =>
  (await get<PaymentDto[]>("/admin/subscriptions", { status, ...q })).data;
export const getPaymentProof = (id: string) => getBlob(`/subscriptions/${id}/proof`);
export const getDefaultExpiry = async (id: string) =>
  (await get<{ expires_at: string }>(`/admin/subscriptions/${id}/default-expiry`)).data.expires_at;
export const confirmPayment = async (id: string, expiresAt: string, notes?: string) =>
  (await send<LicenseDto>("patch", `/admin/subscriptions/${id}/confirm`, { expires_at: expiresAt, notes })).data;
export const rejectPayment = (id: string, notes: string) =>
  send<null>("patch", `/admin/subscriptions/${id}/reject`, { notes });
