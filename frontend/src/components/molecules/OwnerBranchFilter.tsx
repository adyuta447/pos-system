"use client";

import { Select } from "@/components/molecules/Select";
import { useDashboardContext } from "@/hooks/useDashboardContext";
import { UMKM_SCOPE } from "@/lib/scope";

/** Filter cascading UMKM dan cabang khusus role owner, terhubung ke scope dashboard aktif. */
export function OwnerBranchFilter() {
  const { role, branchStore, selectedBranchId, setSelectedBranchId } = useDashboardContext();
  if (role !== "owner" || (branchStore.umkms.length === 0 && branchStore.branches.length === 0)) return null;

  const umkmNames =
    branchStore.umkms.length > 0
      ? branchStore.umkms.map((u) => u.name)
      : [...new Set(branchStore.branches.map((b) => b.umkmName).filter(Boolean))];

  const selectedUmkm =
    selectedBranchId === "all"
      ? "all"
      : selectedBranchId.startsWith(UMKM_SCOPE)
        ? selectedBranchId.slice(UMKM_SCOPE.length)
        : (branchStore.branches.find((b) => b.id === selectedBranchId)?.umkmName ?? "all");

  const filteredBranches =
    selectedUmkm === "all"
      ? branchStore.branches
      : branchStore.branches.filter((b) => b.umkmName === selectedUmkm);

  const selectedBranch =
    selectedBranchId === "all" || selectedBranchId.startsWith(UMKM_SCOPE) ? "all" : selectedBranchId;

  const umkmOptions = [
    { value: "all", label: "Semua UMKM" },
    ...umkmNames.map((name) => ({ value: name, label: name })),
  ];

  const branchOptions = [
    { value: "all", label: "Semua Cabang" },
    ...filteredBranches.map((b) => ({ value: b.id, label: b.name, hint: b.city })),
  ];

  return (
    <div className="flex flex-wrap items-center gap-2">
      <Select
        ariaLabel="Filter UMKM"
        size="sm"
        className="w-[170px]"
        value={selectedUmkm}
        options={umkmOptions}
        onChange={(nextUmkm) => setSelectedBranchId(nextUmkm === "all" ? "all" : `${UMKM_SCOPE}${nextUmkm}`)}
      />
      <Select
        ariaLabel="Filter cabang"
        size="sm"
        className="w-[180px]"
        value={selectedBranch}
        options={branchOptions}
        onChange={(nextBranch) =>
          setSelectedBranchId(
            nextBranch === "all" ? (selectedUmkm === "all" ? "all" : `${UMKM_SCOPE}${selectedUmkm}`) : nextBranch,
          )
        }
      />
    </div>
  );
}
