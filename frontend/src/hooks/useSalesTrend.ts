import { useMemo, useState } from "react";
import type { SalesCategory, SalesRange } from "@/data/mock";
import { useApi } from "@/hooks/useApi";
import { getSummary } from "@/lib/api/resources";
import { toLinePoints, trendQuery } from "@/lib/api/trend";

export const SALES_RANGES: readonly SalesRange[] = ["Mingguan", "Bulanan", "Tahunan"];

const THIS_YEAR = new Date().getFullYear();
const YEARS = [0, 1, 2].map((i) => String(THIS_YEAR - i));
const YEAR_RANGES = [`${THIS_YEAR - 2} - ${THIS_YEAR}`, `${THIS_YEAR - 4} - ${THIS_YEAR}`];
export const YEAR_SELECT_OPTIONS = YEARS.map((y) => ({ value: y, label: `Tahun ${y}` }));
export const YEAR_RANGE_SELECT_OPTIONS = YEAR_RANGES.map((r) => ({ value: r, label: r }));

/** Tren penjualan dari /reports/summary. Kategori produk belum ada di API: selain "Semua" tampil kosong. */
export function useSalesTrend({ branchId, umkmId }: { branchId?: string; umkmId?: string }) {
  const [range, setRange] = useState<SalesRange>("Bulanan");
  const [year, setYear] = useState<string>(YEARS[0]);
  const [yearRange, setYearRange] = useState<string>(YEAR_RANGES[0]);
  const [category, setCategory] = useState<SalesCategory>("Semua");

  const q = useMemo(() => trendQuery(range, year, yearRange), [range, year, yearRange]);
  const res = useApi(`trend:${q.from}|${q.to}|${q.period}|${umkmId ?? ""}|${branchId ?? ""}`, () =>
    getSummary({ ...q, branch_id: branchId, umkm_id: umkmId }),
  );
  const data = res.data && category === "Semua" ? toLinePoints(range, res.data.series, q) : [];
  const seriesTotal = category === "Semua" ? (res.data?.totals.revenue ?? null) : null;

  return {
    range, setRange, year, setYear, yearRange, setYearRange, category, setCategory,
    data, seriesTotal, loading: res.loading, error: res.error, reload: res.reload,
  };
}
