"use client";

import { useRouter } from "next/navigation";
import { OverviewView } from "@/components/organisms/overview/OverviewView";
import { pathFor } from "@/config/nav";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function OverviewPage() {
  const d = useDashboardContext();
  const router = useRouter();

  return (
    <OverviewView
      report={d.view.report}
      summaryState={{ loading: d.summaryStore.loading, error: d.summaryStore.error, onRetry: d.summaryStore.reload }}
      branchId={d.branchId}
      umkmId={d.umkmId}
      transactions={d.view.filteredTxns}
      paging={d.txnPaging}
      onNavigate={(id) => router.push(pathFor(id))}
      onUpdateStatus={d.txnStore.updateStatus}
    />
  );
}
