"use client";

import { ReportsView } from "@/components/organisms/system/ReportsView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function ReportsPage() {
  const { view } = useDashboardContext();

  return (
    <ReportsView
      transactions={view.filteredTxns}
      incomes={view.filteredIncomes}
      expenses={view.filteredExpenses}
      branches={view.visibleBranches}
    />
  );
}
