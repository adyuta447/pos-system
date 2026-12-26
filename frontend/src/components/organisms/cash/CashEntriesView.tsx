"use client";

import { KpiCard } from "@/components/molecules/KpiCard";
import type { CashKind } from "@/config/cash";
import { formatRupiah } from "@/lib/currency";
import type { BranchItem, CashEntry } from "@/types";
import { useCashEntriesView } from "@/hooks/useCashEntriesView";
import { CashEntriesTable } from "./CashEntriesTable";
import { CashEntryFilters } from "./CashEntryFilters";

interface CashEntriesViewProps {
  kind: CashKind;
  entries: CashEntry[];
  branches: BranchItem[];
}

/** Halaman Pemasukan dan Pengeluaran: ringkasan dan daftar laporan dengan filter. */
export function CashEntriesView({ kind, entries, branches }: CashEntriesViewProps) {
  const view = useCashEntriesView({ kind, entries });
  const { copy } = view;
  const label = copy.noun.toUpperCase();

  return (
    <div className="grid gap-4">
      <section className="grid grid-cols-1 gap-3.5 sm:grid-cols-3">
        <KpiCard
          label={`TOTAL ${label}`}
          value={formatRupiah(view.total)}
          delta={`${view.visible.length} catatan`}
          bars={[0.4, 0.65, 0.5, 0.85, 0.6, 0.7, 0.9, 0.55]}
          hi={[6]}
        />
        <KpiCard
          label={`${label} TUNAI (LACI)`}
          value={formatRupiah(view.totalCash)}
          delta={copy.cashDelta}
          bars={[0.5, 0.4, 0.75, 0.6, 0.8, 0.5, 0.65, 0.7]}
          hi={[4]}
        />
        <KpiCard
          label={`${label} NON-TUNAI`}
          value={formatRupiah(view.totalNonCash)}
          delta={copy.nonCashDelta}
          bars={[0.3, 0.5, 0.45, 0.7, 0.55, 0.85, 0.6, 0.4]}
          hi={[5]}
        />
      </section>

      <div className="grid min-w-0 content-start gap-3">
        <CashEntryFilters view={view} />
        <CashEntriesTable view={view} branches={branches} />
      </div>
    </div>
  );
}
