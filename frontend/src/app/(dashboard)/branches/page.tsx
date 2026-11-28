"use client";

import { BranchesView } from "@/components/organisms/system/BranchesView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function BranchesPage() {
  const d = useDashboardContext();

  return <BranchesView branches={d.branchStore.branches} role={d.role} onToggleLicense={d.branchStore.toggleLicense} />;
}
