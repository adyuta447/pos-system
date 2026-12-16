import { useState } from "react";
import { useApi } from "@/hooks/useApi";
import { ApiError } from "@/lib/api/client";
import { toBranchItem, toPayment, withLicense } from "@/lib/api/mappers";
import { PAGE_SIZES } from "@/lib/paginate";
import { ALL_DATES, type PaymentFilter } from "@/lib/paymentFilter";
import { getUmkm, listAdminPayments, listAllLicenses, listOwners, listUmkmBranches, revokeLicense } from "@/lib/api/resources";

export const UMKM_TABS = ["Cabang", "Pembayaran"] as const;

/** null bila UMKM tidak ada. */
async function load(umkmId: string) {
  try {
    const q = { umkm_id: umkmId };
    const [umkm, branches, licenses, payments, owners] = await Promise.all([
      getUmkm(umkmId),
      listUmkmBranches(umkmId),
      listAllLicenses(q),
      listAdminPayments(undefined, q),
      listOwners(),
    ]);
    return {
      umkm,
      owner: owners.find((o) => o.id === umkm.owner_id) ?? null,
      branches: branches.map((b) => withLicense(toBranchItem(b, umkm.name), licenses)),
      licenses,
      payments: [...payments].sort((a, b) => b.created_at.localeCompare(a.created_at)).map(toPayment),
    };
  } catch (err) {
    if (err instanceof ApiError && err.status === 404) return null;
    throw err;
  }
}

/** Data satu UMKM untuk superadmin, beserta tab dan halaman tabel (disimpan di sini agar bertahan saat muat ulang). */
export function useUmkmDetail(umkmId: string, onChanged: () => void) {
  const q = useApi(`umkm-detail:${umkmId}`, () => load(umkmId));
  const [tab, setTab] = useState<string>(UMKM_TABS[0]);
  const [page, setPage] = useState(1);
  const [pageSize, setSize] = useState<number>(PAGE_SIZES[0]);
  const [filter, setFilter] = useState<PaymentFilter>({ status: "Semua", date: ALL_DATES });

  function selectTab(next: string) {
    setTab(next);
    setPage(1);
  }

  function setPageSize(size: number) {
    setSize(size);
    setPage(1);
  }

  function changeFilter(next: PaymentFilter) {
    setFilter(next);
    setPage(1);
  }

  /** Setelah data berubah: muat ulang halaman ini dan daftar di layout. */
  function refresh() {
    q.reload();
    onChanged();
  }

  async function revoke(licenseId: string) {
    try {
      await revokeLicense(licenseId);
      refresh();
    } catch (err) {
      window.alert((err as Error).message);
    }
  }

  return {
    data: q.data,
    notFound: q.data === null,
    loading: q.loading,
    error: q.error,
    reload: q.reload,
    revoke,
    refresh,
    filter,
    changeFilter,
    tab,
    selectTab,
    page,
    setPage,
    pageSize,
    setPageSize,
  };
}

export type UmkmDetail = NonNullable<ReturnType<typeof useUmkmDetail>["data"]>;
