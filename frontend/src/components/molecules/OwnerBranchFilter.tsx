"use client";

import { Select } from "@/components/molecules/Select";
import { useDashboardContext } from "@/hooks/useDashboardContext";
import { UMKM_SCOPE } from "@/lib/scope";

/** Filter dropdown cabang khusus role owner, terhubung ke scope dashboard aktif. */
export function OwnerBranchFilter({ className = "w-[180px]" }: { className?: string }) {
  const { role, branchStore, selectedBranchId, setSelectedBranchId } = useDashboardContext();
  if (role !== "owner" || branchStore.branches.length === 0) return null;

  const value = selectedBranchId.startsWith(UMKM_SCOPE) ? "all" : selectedBranchId;
  const options = [
    { value: "all", label: "Semua Cabang" },
    ...branchStore.branches.map((b) => ({ value: b.id, label: b.name, hint: b.city })),
  ];

  return (
    <Select
      ariaLabel="Filter cabang"
      size="sm"
      className={className}
      value={value}
      options={options}
      onChange={setSelectedBranchId}
    />
  );
}
