import { useState } from "react";
import { rangePresets } from "@/lib/date";

/** Arus kas harian butuh data pengeluaran, yang belum punya endpoint: panel tampil tanpa angka. */
export function useRevenueBreakdown() {
  const [rangeLabel, setRangeLabel] = useState(() => rangePresets()[0]);
  return { rangeLabel, setRangeLabel, netProfit: null as number | null };
}
