import type { SalesCategory } from "../types/sales";

export const SALES_CATEGORIES = [
  "Semua",
  "Minuman",
  "Makanan",
  "Kemasan",
  "Bahan Baku",
  "Lainnya",
] as const satisfies readonly SalesCategory[];
