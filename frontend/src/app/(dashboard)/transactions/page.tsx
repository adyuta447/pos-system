"use client";

import { TransactionsTable } from "@/components/organisms/transactions/TransactionsTable";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function TransactionsPage() {
  const d = useDashboardContext();

  return (
    <TransactionsTable
      transactions={d.view.filteredTxns}
      paging={d.txnPaging}
      title="SEMUA TRANSAKSI"
      fadeBottom={false}
      onUpdateStatus={d.txnStore.updateStatus}
    />
  );
}
