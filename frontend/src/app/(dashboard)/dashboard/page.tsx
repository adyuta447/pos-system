"use client";

import { useRouter } from "next/navigation";
import { OverviewView } from "@/components/organisms/overview/OverviewView";
import { pathFor } from "@/config/nav";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function OverviewPage() {
  const d = useDashboardContext();
  const router = useRouter();
  const { view } = d;

  return (
    <OverviewView
      totalIncome={view.totalIncome}
      totalExpense={view.totalExpense}
      expenseCount={view.filteredExpenses.length}
      validTxnCount={view.validTxnCount}
      branchFactor={view.branchFactor}
      transactions={view.filteredTxns}
      onNavigate={(id) => router.push(pathFor(id))}
      onUpdateStatus={d.txnStore.updateStatus}
    />
  );
}
