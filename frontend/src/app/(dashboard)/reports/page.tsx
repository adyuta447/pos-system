"use client";

import { LoadState } from "@/components/molecules/LoadState";
import { OwnerBranchFilter } from "@/components/molecules/OwnerBranchFilter";
import { ReportsView } from "@/components/organisms/system/ReportsView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function ReportsPage() {
  const { role, view, summaryStore } = useDashboardContext();

  return (
    <div className="grid gap-4">
      {role === "owner" && (
        <div className="flex justify-end">
          <OwnerBranchFilter />
        </div>
      )}
      <LoadState loading={summaryStore.loading} error={summaryStore.error} onRetry={summaryStore.reload}>
        <ReportsView report={view.report} />
      </LoadState>
    </div>
  );
}
