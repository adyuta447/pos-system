import { useState } from "react";

/** Arus kas harian butuh data pengeluaran, yang belum punya endpoint: panel tampil tanpa angka. */
export function useRevenueBreakdown() {
  const [rangeLabel, setRangeLabel] = useState("Bulan ini");
  return { rangeLabel, setRangeLabel, netProfit: null as number | null };
}
