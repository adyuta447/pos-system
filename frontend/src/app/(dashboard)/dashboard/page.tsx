"use client";

import { useRouter } from "next/navigation";
import { OverviewView } from "@/components/organisms/overview/OverviewView";
import { pathFor } from "@/config/nav";
import { useDashboardContext } from "@/hooks/useDashboardContext";
import { notifyUnavailable } from "@/lib/api/resources";

export default function OverviewPage() {
  const d = useDashboardContext();
  const router = useRouter();

  return (
    <OverviewView
      report={d.view.report}
      summaryState={{ loading: d.summaryStore.loading, error: d.summaryStore.error, onRetry: d.summaryStore.reload }}
      branchId={d.branchId}
      transactions={d.view.filteredTxns}
      paging={d.txnPaging}
      onNavigate={(id) => router.push(pathFor(id))}
      onAddExpense={notifyUnavailable}
      onUpdateStatus={d.txnStore.updateStatus}
    />
  );
}
