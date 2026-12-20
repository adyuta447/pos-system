import { useState } from "react";
import type { PosTxnStatus } from "@/data/mock";
import { useApi } from "@/hooks/useApi";
import { toPosTxn } from "@/lib/api/mappers";
import type { ApiRange } from "@/lib/api/period";
import { PAGE_SIZES } from "@/lib/paginate";
import { listTransactions, notifyUnavailable } from "@/lib/api/resources";

interface UseTxnStoreProps {
  /** null bila peran tidak boleh melihat transaksi. */
  range: ApiRange | null;
  branchId?: string;
  umkmId?: string;
}

/** Transaksi per halaman dari API; filter cabang/tanggal dan halaman dikirim sebagai query. */
export function useTxnStore({ range, branchId, umkmId }: UseTxnStoreProps) {
  const [page, setPage] = useState(1);
  const [pageSize, setSize] = useState<number>(PAGE_SIZES[0]);
  function setPageSize(size: number) {
    setSize(size);
    setPage(1);
  }
  const filterKey = range ? `${range.from}|${range.to}|${umkmId ?? ""}|${branchId ?? ""}` : null;
  // Filter berganti → kembali ke halaman 1 (state disimpan bersama filternya).
  const [pageFor, setPageFor] = useState(filterKey);
  if (pageFor !== filterKey) {
    setPageFor(filterKey);
    setPage(1);
  }
  const q = useApi(filterKey && `txns:${filterKey}|${page}|${pageSize}`, () =>
    listTransactions({ ...range!, branch_id: branchId, umkm_id: umkmId, page, limit: pageSize }),
  );

  return {
    txns: (q.data?.items ?? []).map(toPosTxn),
    total: q.data?.meta.total ?? 0,
    totalPages: q.data?.meta.last_page ?? 1,
    page,
    setPage,
    pageSize,
    setPageSize,
    loading: q.loading,
    error: q.error,
    reload: q.reload,
    // Ubah status transaksi belum punya endpoint.
    updateStatus: notifyUnavailable as (id: string, status: PosTxnStatus) => void,
  };
}
