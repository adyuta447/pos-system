import type { ProductItem } from "@/data/mock";
import { notifyUnavailable } from "@/lib/api/resources";

const NO_PRODUCTS: ProductItem[] = [];

/** Produk & stok belum punya endpoint (modul catalog masih TODO). */
export function useProductStore() {
  return {
    products: NO_PRODUCTS,
    adjustStock: notifyUnavailable as (id: string, delta: number) => void,
    addProduct: notifyUnavailable as (item: Omit<ProductItem, "id" | "active">) => void,
  };
}
