"use client";

import { OwnerBranchFilter } from "@/components/molecules/OwnerBranchFilter";
import { TransactionsTable } from "@/components/organisms/transactions/TransactionsTable";
import { useDashboardContext } from "@/hooks/useDashboardContext";
import { notifyUnavailable } from "@/lib/api/resources";

export default function TransactionsPage() {
  const d = useDashboardContext();

  return (
    <TransactionsTable
      transactions={d.view.filteredTxns}
      paging={d.txnPaging}
      title="SEMUA TRANSAKSI"
      fadeBottom={false}
      branchFilter={<OwnerBranchFilter />}
      onAddExpense={notifyUnavailable}
      onUpdateStatus={d.txnStore.updateStatus}
    />
  );
}
