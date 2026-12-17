import { useApi } from "@/hooks/useApi";
import { toCashEntry } from "@/lib/api/mappers";
import type { ApiRange } from "@/lib/api/period";
import { listExpenses } from "@/lib/api/resources";
import type { CashEntry } from "@/types";

const NO_ENTRIES: CashEntry[] = [];

interface UseCashStoreProps {
  /** null bila peran tidak boleh melihat pengeluaran. */
  range: ApiRange | null;
  branchId?: string;
  umkmId?: string;
}

/** Pengeluaran dari API GET /expenses; pemasukan tetap kosong karena belum ada endpoint. */
export function useCashStore({ range, branchId, umkmId }: UseCashStoreProps) {
  const filterKey = range ? `${range.from}|${range.to}|${umkmId ?? ""}|${branchId ?? ""}` : null;
  const q = useApi(filterKey && `expenses:${filterKey}`, () =>
    listExpenses({ ...range!, branch_id: branchId, umkm_id: umkmId, page: 1, limit: 200 }),
  );

  return {
    expenses: (q.data?.items ?? []).map(toCashEntry),
    incomes: NO_ENTRIES,
    loading: q.loading,
    error: q.error,
    reload: q.reload,
  };
}
