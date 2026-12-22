import { INITIAL_EXPENSES, type CashEntry } from "@/data/mock";
import { useMockDataMode } from "@/hooks/useMockDataMode";

const NO_ENTRIES: CashEntry[] = [];

/** Pengeluaran memakai data contoh di sesi demo/mock; di luar itu tetap belum tersedia. */
export function useCashStore() {
  const mockData = useMockDataMode();
  return {
    expenses: mockData ? INITIAL_EXPENSES : NO_ENTRIES,
    incomes: NO_ENTRIES,
  };
}
