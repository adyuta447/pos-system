import { useState } from "react";
import type { PosTxnStatus } from "@/data/mock";
import { useApi } from "@/hooks/useApi";
import { toPosTxn } from "@/lib/api/mappers";
import type { ApiRange } from "@/lib/api/period";
import { listTransactions, notifyUnavailable } from "@/lib/api/resources";

export const TXN_PAGE_SIZE = 8;

interface UseTxnStoreProps {
  /** null bila peran tidak boleh melihat transaksi. */
  range: ApiRange | null;
  branchId?: string;
}

/** Transaksi per halaman dari API; filter cabang/tanggal dan halaman dikirim sebagai query. */
export function useTxnStore({ range, branchId }: UseTxnStoreProps) {
  const [page, setPage] = useState(1);
  const filterKey = range ? `${range.from}|${range.to}|${branchId ?? ""}` : null;
  // Filter berganti → kembali ke halaman 1 (state disimpan bersama filternya).
  const [pageFor, setPageFor] = useState(filterKey);
  if (pageFor !== filterKey) {
    setPageFor(filterKey);
    setPage(1);
  }
  const q = useApi(filterKey && `txns:${filterKey}|${page}`, () =>
    listTransactions({ ...range!, branch_id: branchId, page, limit: TXN_PAGE_SIZE }),
  );

  return {
    txns: (q.data?.items ?? []).map(toPosTxn),
    total: q.data?.meta.total ?? 0,
    totalPages: q.data?.meta.last_page ?? 1,
    page,
    setPage,
    loading: q.loading,
    error: q.error,
    reload: q.reload,
    // Ubah status transaksi belum punya endpoint.
    updateStatus: notifyUnavailable as (id: string, status: PosTxnStatus) => void,
  };
}
