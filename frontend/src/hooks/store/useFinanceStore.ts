import { useApi } from "@/hooks/useApi";
import type { ApiRange } from "@/lib/api/period";
import { getFinance } from "@/lib/api/resources";

/** Ringkasan keuangan (laba bersih dan pengeluaran) untuk periode header; null range = tanpa akses. */
export function useFinanceStore({ range, branchId, umkmId }: { range: ApiRange | null; branchId?: string; umkmId?: string }) {
  const q = useApi(range && `finance:${range.from}|${range.to}|${range.period}|${umkmId ?? ""}|${branchId ?? ""}`, () =>
    getFinance({ ...range!, branch_id: branchId, umkm_id: umkmId }),
  );
  return { finance: q.data ?? null, loading: q.loading, error: q.error, reload: q.reload };
}
