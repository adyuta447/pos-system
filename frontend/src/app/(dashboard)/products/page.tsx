"use client";

import { ProductsView } from "@/components/organisms/products/ProductsView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function ProductsPage() {
  const d = useDashboardContext();

  return (
    <ProductsView
      products={d.view.filteredProducts}
      branches={d.view.visibleBranches}
      role={d.role}
      onAdjustStock={d.productStore.adjustStock}
      onAddProduct={d.productStore.addProduct}
    />
  );
}
