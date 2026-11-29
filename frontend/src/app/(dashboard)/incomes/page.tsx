"use client";

import { CashEntriesView } from "@/components/organisms/cash/CashEntriesView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function IncomesPage() {
  const { view, role, cash } = useDashboardContext();

  return (
    <CashEntriesView
      kind="income"
      entries={view.filteredIncomes}
      branches={view.visibleBranches}
      role={role}
      onAdd={cash.addIncome}
      onDelete={cash.deleteIncome}
    />
  );
}
