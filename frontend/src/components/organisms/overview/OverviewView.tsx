import { KpiCard } from "@/components/molecules/KpiCard";
import { LoadState } from "@/components/molecules/LoadState";
import { TransactionsTable, type TxnPaging } from "@/components/organisms/transactions/TransactionsTable";
import type { PageId } from "@/config/nav";
import type { PosTxn, PosTxnStatus } from "@/types";
import { formatRupiahOrDash } from "@/lib/currency";
import type { ReportData } from "@/lib/api/mappers";
import { RevenueBreakdown } from "./RevenueBreakdown";
import { SalesTrend } from "./SalesTrend";

interface OverviewViewProps {
  report: ReportData;
  summaryState: { loading: boolean; error: string | null; onRetry: () => void };
  branchId?: string;
  umkmId?: string;
  transactions: PosTxn[];
  paging: TxnPaging;
  onNavigate: (page: PageId) => void;
  onUpdateStatus: (id: string, status: PosTxnStatus) => void;
}

export function OverviewView({ report, summaryState, branchId, umkmId, transactions, paging, onNavigate, onUpdateStatus }: OverviewViewProps) {
  return (
    <div className="grid gap-3.5">
      <LoadState {...summaryState}>
      <section aria-label="Ringkasan metrik utama" className="grid grid-cols-1 gap-3.5 sm:grid-cols-2 xl:grid-cols-4">
        <KpiCard label="TOTAL PEMASUKAN" value={formatRupiahOrDash(report.pemasukan)} />
        <KpiCard label="TOTAL PENGELUARAN" value={formatRupiahOrDash(report.pengeluaran)} />
        <KpiCard label="LABA BERSIH" value={formatRupiahOrDash(report.selisihBersih)} />
        <KpiCard
          label="TOTAL TRANSAKSI"
          value={report.validTxnCount === null ? "—" : `${report.validTxnCount}`}
          unit="Transaksi"
        />
      </section>
      </LoadState>

      <section className="grid gap-3.5 xl:grid-cols-[2.2fr_1fr]">
        <SalesTrend branchId={branchId} umkmId={umkmId} />
        <RevenueBreakdown onOpenReports={() => onNavigate("reports")} />
      </section>

      <TransactionsTable
        transactions={transactions}
        paging={paging}
        onUpdateStatus={onUpdateStatus}
      />
    </div>
  );
}
