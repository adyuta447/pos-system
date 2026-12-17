import { KpiCard } from "@/components/molecules/KpiCard";
import { formatRupiahOrDash } from "@/lib/currency";
import type { ReportData } from "@/lib/api/mappers";
import { ReportsBranchTable } from "./ReportsBranchTable";

interface ReportsViewProps {
  report: ReportData;
}

export function ReportsView({ report: r }: ReportsViewProps) {
  return (
    <div className="grid gap-4">
      <section className="grid grid-cols-1 gap-3.5 sm:grid-cols-2 xl:grid-cols-4">
        <KpiCard
          label="PEMASUKAN BERSIH"
          value={formatRupiahOrDash(r.pemasukan)}
          delta={r.validTxnCount === null ? undefined : `${r.validTxnCount} transaksi`}
        />
        <KpiCard label="PENGELUARAN" value={formatRupiahOrDash(r.pengeluaran)} />
        <KpiCard label="SELISIH BERSIH" value={formatRupiahOrDash(r.selisihBersih)} />
        <KpiCard
          label="TUNAI MASUK"
          value={formatRupiahOrDash(r.tunaiMasuk)}
          delta={r.qrisMasuk === null ? undefined : `QRIS: ${formatRupiahOrDash(r.qrisMasuk)}`}
        />
      </section>
      <ReportsBranchTable rows={r.branchRows} />
    </div>
  );
}
