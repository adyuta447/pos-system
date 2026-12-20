export type CashKind = "income" | "expense";

export const CASH_COPY = {
  expense: {
    noun: "Pengeluaran",
    presets: ["Bahan baku", "Logistik", "Operasional", "Kemasan", "Lainnya"],
    listTitle: "DAFTAR PENGELUARAN VARIABEL",
    cashDelta: "Mengurangi kas laci",
    nonCashDelta: "Transfer / rekening",
  },
  income: {
    noun: "Pemasukan",
    presets: ["Pesanan katering", "Penjualan offline", "Konsinyasi", "Modal tambahan", "Lainnya"],
    listTitle: "DAFTAR PEMASUKAN DI LUAR KASIR",
    cashDelta: "Menambah kas laci",
    nonCashDelta: "Transfer / QRIS / rekening",
  },
} as const;

export const SOURCE_OPTIONS = [
  { value: "Tunai (Laci)", label: "Tunai (Laci)" },
  { value: "Non-tunai", label: "Non-tunai" },
];
