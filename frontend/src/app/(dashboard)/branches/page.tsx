"use client";

import { LoadState } from "@/components/molecules/LoadState";
import { BranchesView } from "@/components/organisms/system/BranchesView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function BranchesPage() {
  const { branchStore, role } = useDashboardContext();

  return (
    <LoadState loading={branchStore.loading} error={branchStore.error} onRetry={branchStore.reload}>
      <BranchesView branches={branchStore.branches} role={role} onToggleLicense={branchStore.toggleLicense} />
    </LoadState>
  );
}
