"use client";

import Link from "next/link";
import { use } from "react";
import { ArrowLeft } from "lucide-react";
import { LoadState } from "@/components/molecules/LoadState";
import { UmkmDetailView } from "@/components/organisms/umkm/UmkmDetailView";
import { useDashboardContext } from "@/hooks/useDashboardContext";
import { useDemoGuard } from "@/hooks/useDemoGuard";
import { useUmkmDetail } from "@/hooks/useUmkmDetail";

export default function UmkmDetailPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  // Daftar UMKM di layout ikut dimuat ulang supaya status cabangnya tidak basi.
  const { branchStore } = useDashboardContext();
  const { guard } = useDemoGuard();
  const d = useUmkmDetail(id, branchStore.reload);

  return (
    <div className="flex flex-col gap-3">
      <Link
        href="/branches"
        className="flex w-fit items-center gap-1.5 rounded-sm2 text-[13px] text-ink-2 hover:text-ink focus-visible:outline-2 focus-visible:outline-ink"
      >
        <ArrowLeft aria-hidden="true" className="size-3.5" /> Kembali ke daftar UMKM
      </Link>
      <LoadState loading={d.loading} error={d.error} onRetry={d.reload}>
        {d.data ? (
          <UmkmDetailView
            data={d.data}
            tab={d.tab}
            onTabChange={d.selectTab}
            page={d.page}
            onPageChange={d.setPage}
            pageSize={d.pageSize}
            onPageSizeChange={d.setPageSize}
            onRevoke={guard(d.revoke)}
            filter={d.filter}
            onFilterChange={d.changeFilter}
            onPaymentConfirmed={d.refresh}
            guard={guard}
          />
        ) : (
          d.notFound && <p className="py-10 text-center text-[13px] text-ink-2">UMKM tidak ditemukan.</p>
        )}
      </LoadState>
    </div>
  );
}
