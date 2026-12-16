"use client";

import type { ReactNode } from "react";
import { Plus } from "lucide-react";
import { Button } from "@/components/atoms/Button";
import { Panel } from "@/components/molecules/Panel";
import { LoadState } from "@/components/molecules/LoadState";
import { SearchInput } from "@/components/molecules/SearchInput";
import type { PosTxn, PosTxnStatus } from "@/data/mock";
import { useTransactionsTable } from "@/hooks/useTransactionsTable";
import { TransactionDetailDialog } from "./TransactionDetailDialog";
import { TransactionRow } from "./TransactionRow";
import { TransactionsFooter } from "./TransactionsFooter";
import { TransactionsHeadRow } from "./TransactionsHeadRow";

/** Halaman transaksi dari API beserta status pemuatannya. */
export interface TxnPaging {
  page: number;
  pageSize: number;
  onPageSizeChange: (size: number) => void;
  totalPages: number;
  total: number;
  onPageChange: (page: number) => void;
  loading: boolean;
  error: string | null;
  onRetry: () => void;
}

interface TransactionsTableProps {
  transactions: PosTxn[];
  paging: TxnPaging;
  title?: string;
  fadeBottom?: boolean;
  branchFilter?: ReactNode;
  onAddExpense?: () => void;
  onUpdateStatus?: (id: string, status: PosTxnStatus) => void;
}

export function TransactionsTable({
  transactions,
  paging,
  title = "TRANSAKSI TERBARU",
  fadeBottom = true,
  branchFilter,
  onAddExpense,
  onUpdateStatus,
}: TransactionsTableProps) {
  const table = useTransactionsTable({ transactions, fadeBottom, paging });

  return (
    <>
      <Panel
        title={title}
        infoText="Klik header kolom untuk mengurutkan, atau tekan tombol aksi untuk melihat detail struk dan status."
        actions={
          <>
            {branchFilter}
            <SearchInput
              variant="white"
              placeholder="Cari transaksi..."
              value={table.query}
              onChange={table.changeQuery}
              className="w-[225px] max-sm:hidden"
            />
            {onAddExpense && (
              <Button size="sm" onClick={onAddExpense}>
                <Plus className="size-3.5" /> Catat Pengeluaran
              </Button>
            )}
          </>
        }
        bodyClassName="overflow-visible"
      >
        <div className="no-scrollbar overflow-x-auto rounded-t-[inherit]">
          <div className="min-w-[820px]">
            <TransactionsHeadRow
              sortKey={table.sortKey}
              onSort={table.toggleSort}
            />
            <div
              className={
                table.showBlurredPreview ? "[mask-image:linear-gradient(to_bottom,#000_62%,transparent_100%)]" : undefined
              }
            >
              <LoadState loading={paging.loading} error={paging.error} onRetry={paging.onRetry} empty={paging.total === 0}>
              {table.visibleRows.length === 0 ? (
                <div className="px-4 py-8 text-center text-[13px] text-ink-3">
                  Tidak ada transaksi yang sesuai dengan pencarian.
                </div>
              ) : (
                table.visibleRows.map((t, idx) => (
                  <TransactionRow
                    key={t.id}
                    txn={t}
                    rowNumber={(table.page - 1) * table.pageSize + idx + 1}
                    onOpen={() => table.openDetail(t)}
                  />
                ))
              )}
              </LoadState>
            </div>
          </div>
        </div>
        {!paging.loading && !paging.error && <TransactionsFooter table={table} fadeBottom={fadeBottom} />}
      </Panel>

      {table.detailTxn && (
        <TransactionDetailDialog txn={table.detailTxn} onClose={table.closeDetail} onUpdateStatus={onUpdateStatus} />
      )}
    </>
  );
}
