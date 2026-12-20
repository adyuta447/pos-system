"use client";

import { LoadState } from "@/components/molecules/LoadState";
import { ReportsView } from "@/components/organisms/system/ReportsView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function ReportsPage() {
  const { view, summaryStore } = useDashboardContext();

  return (
    <LoadState loading={summaryStore.loading} error={summaryStore.error} onRetry={summaryStore.reload}>
      <ReportsView report={view.report} />
    </LoadState>
  );
}
