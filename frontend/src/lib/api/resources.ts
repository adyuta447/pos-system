import { get, send, type PageMeta } from "./index";
import type { BranchDto, LicenseDto, SettingsDto, SummaryDto, TxnDto, UmkmDto } from "./mappers";
import type { ApiRange } from "./period";

export const UNAVAILABLE = "Fitur ini belum tersedia";

// shortcut: alert bawaan browser, ganti dengan toast bila proyek sudah punya komponennya.
export const notifyUnavailable = () => window.alert(UNAVAILABLE);

export type TxnQuery = ApiRange & { page: number; limit: number; branch_id?: string };

export const getMyUmkm = async () => (await get<UmkmDto>("/umkm")).data;
export const listBranches = async () => (await get<BranchDto[]>("/branches")).data;
export const listUmkms = async () => (await get<UmkmDto[]>("/admin/umkms")).data;
export const listUmkmBranches = async (umkmId: string) => (await get<BranchDto[]>(`/admin/umkms/${umkmId}/branches`)).data;
export const getSettings = async (branchId: string) => (await get<SettingsDto>(`/branches/${branchId}/settings`)).data;
export const listAllLicenses = async () => (await get<LicenseDto[]>("/admin/licenses")).data;
export const listBranchLicenses = async (branchId: string) =>
  (await get<{ licenses: LicenseDto[] }>(`/branches/${branchId}/licenses`)).data.licenses;
export const revokeLicense = (licenseId: string) => send<null>("patch", `/admin/licenses/${licenseId}/revoke`);

export async function listTransactions(q: TxnQuery): Promise<{ items: TxnDto[]; meta: PageMeta }> {
  const { page, limit, branch_id, from, to } = q;
  const res = await get<TxnDto[]>("/transactions", { page, limit, branch_id, from, to });
  return { items: res.data, meta: res.meta ?? { current_page: 1, per_page: q.limit, total: res.data.length, last_page: 1 } };
}

export async function getSummary(q: ApiRange & { branch_id?: string }): Promise<SummaryDto> {
  return (await get<SummaryDto>("/reports/summary", q)).data;
}
