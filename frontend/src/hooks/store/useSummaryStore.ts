import { useApi } from "@/hooks/useApi";
import type { ApiRange } from "@/lib/api/period";
import { getSummary } from "@/lib/api/resources";

/** Ringkasan penjualan untuk periode header; null range = peran tanpa akses laporan. */
export function useSummaryStore({ range, branchId, umkmId }: { range: ApiRange | null; branchId?: string; umkmId?: string }) {
  const q = useApi(range && `summary:${range.from}|${range.to}|${range.period}|${umkmId ?? ""}|${branchId ?? ""}`, () =>
    getSummary({ ...range!, branch_id: branchId, umkm_id: umkmId }),
  );
  return { summary: q.data ?? null, loading: q.loading, error: q.error, reload: q.reload };
}
