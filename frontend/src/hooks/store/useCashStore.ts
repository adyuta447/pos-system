import type { CashEntry } from "@/data/mock";
import { notifyUnavailable } from "@/lib/api/resources";

type NewCashEntry = Omit<CashEntry, "id" | "date">;

const NO_ENTRIES: CashEntry[] = [];

/** Pemasukan/pengeluaran manual belum punya endpoint: daftar kosong, simpan/hapus memberi tahu belum tersedia. */
export function useCashStore() {
  return {
    expenses: NO_ENTRIES,
    incomes: NO_ENTRIES,
    addExpense: notifyUnavailable as (item: NewCashEntry) => void,
    deleteExpense: notifyUnavailable as (id: string) => void,
    addIncome: notifyUnavailable as (item: NewCashEntry) => void,
    deleteIncome: notifyUnavailable as (id: string) => void,
  };
}
