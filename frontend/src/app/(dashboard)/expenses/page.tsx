"use client";

import { CashEntriesView } from "@/components/organisms/cash/CashEntriesView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function ExpensesPage() {
  const { view } = useDashboardContext();

  return <CashEntriesView kind="expense" entries={view.filteredExpenses} branches={view.visibleBranches} />;
}
