"use client";

import { useRouter } from "next/navigation";
import { TransactionsTable } from "@/components/organisms/transactions/TransactionsTable";
import { pathFor } from "@/config/nav";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function TransactionsPage() {
  const d = useDashboardContext();
  const router = useRouter();

  return (
    <TransactionsTable
      transactions={d.view.filteredTxns}
      title="SEMUA TRANSAKSI"
      fadeBottom={false}
      onAddExpense={() => router.push(pathFor("expenses"))}
      onUpdateStatus={d.txnStore.updateStatus}
    />
  );
}
