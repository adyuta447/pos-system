import { get, send, type PageMeta } from "./index";
import type { BranchAdminDto, BranchDto, LicenseDto, OwnerDto, SettingsDto, SummaryDto, TxnDto, UmkmDto } from "./mappers";
import type { ApiRange } from "./period";

export const UNAVAILABLE = "Fitur ini belum tersedia";

// shortcut: alert bawaan browser, ganti dengan toast bila proyek sudah punya komponennya.
export const notifyUnavailable = () => window.alert(UNAVAILABLE);

export type TxnQuery = ApiRange & { page: number; limit: number; branch_id?: string };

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
