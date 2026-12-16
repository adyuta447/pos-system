"use client";

import { useState } from "react";
import { Ban } from "lucide-react";
import { ConfirmDialog } from "@/components/molecules/ConfirmDialog";
import { PaginationBar } from "@/components/molecules/PaginationBar";
import { Segmented } from "@/components/molecules/Segmented";
import { ConfirmPaymentDialog } from "@/components/organisms/system/ConfirmPaymentDialog";
import { PaymentProofDialog } from "@/components/organisms/system/PaymentProofDialog";
import { UMKM_TABS, type UmkmDetail } from "@/hooks/useUmkmDetail";
import type { Payment } from "@/lib/api/mappers";
import { paginate } from "@/lib/paginate";
import { filterPayments, type PaymentFilter } from "@/lib/paymentFilter";
import { LicenseDetailDialog } from "./LicenseDetailDialog";
import { UmkmBranchesTable } from "./UmkmBranchesTable";
import { UmkmInfoPanels } from "./UmkmInfoPanels";
import { PaymentFilters } from "@/components/molecules/PaymentFilters";
import { UmkmPaymentsTable } from "./UmkmPaymentsTable";

interface UmkmDetailViewProps {
  data: UmkmDetail;
  tab: string;
  onTabChange: (tab: string) => void;
  page: number;
  onPageChange: (page: number) => void;
  pageSize: number;
  onPageSizeChange: (size: number) => void;
  onRevoke: (licenseId: string) => void;
  filter: PaymentFilter;
  onFilterChange: (filter: PaymentFilter) => void;
  onPaymentConfirmed: () => void;
  /** Membungkus aksi yang tidak tersedia di mode demo. */
  guard: <A extends unknown[]>(action: (...args: A) => void) => (...args: A) => void;
}

export function UmkmDetailView({ data, tab, onTabChange, page, onPageChange, pageSize, onPageSizeChange, onRevoke, filter, onFilterChange, onPaymentConfirmed, guard }: UmkmDetailViewProps) {
  const [openBranchId, setOpenBranchId] = useState<string | null>(null);
  const [confirming, setConfirming] = useState(false);
  const [paymentDialog, setPaymentDialog] = useState<{ kind: "proof" | "confirm"; payment: Payment } | null>(null);
  const matched = filterPayments(data.payments, filter);
  const branches = paginate(data.branches, page, pageSize);
  const payments = paginate(matched, page, pageSize);
  const onBranches = tab === UMKM_TABS[0];
  const current = onBranches ? branches : payments;

  const openBranch = data.branches.find((b) => b.id === openBranchId);
  const license = data.licenses.find((l) => l.id === openBranch?.licenseId);
  const payment = data.payments.find((p) => p.id === license?.subscription_transaction_id) ?? null;

  function closeLicense() {
    setConfirming(false);
    setOpenBranchId(null);
  }

  return (
    <div className="flex flex-col gap-4">
      <UmkmInfoPanels umkm={data.umkm} owner={data.owner} branchCount={data.branches.length} />
      {/* Tanpa judul panel: subtab sudah menamai isinya, filter sejajar di kanannya. */}
      <section className="tray flex flex-col">
        <div className="flex min-h-12 flex-wrap items-center justify-between gap-2 px-2 py-1.5">
          <Segmented options={UMKM_TABS} value={tab} onChange={onTabChange} />
          {tab === UMKM_TABS[1] && <PaymentFilters filter={filter} onChange={onFilterChange} />}
        </div>
        <div className="inner-card">
        {tab === UMKM_TABS[0] ? (
          <UmkmBranchesTable branches={branches.items} licenses={data.licenses} onOpenLicense={(b) => setOpenBranchId(b.id)} />
        ) : (
          <UmkmPaymentsTable
              payments={payments.items}
              emptyText={data.payments.length === 0 ? "Belum ada pembayaran." : "Tidak ada pembayaran yang cocok dengan filter."}
              onViewProof={(payment) => setPaymentDialog({ kind: "proof", payment })}
              onConfirm={guard((payment: Payment) => setPaymentDialog({ kind: "confirm", payment }))}
            />
        )}
        <PaginationBar
          page={current.page}
          totalPages={current.totalPages}
          total={onBranches ? data.branches.length : matched.length}
          pageSize={pageSize}
          noun={onBranches ? "cabang" : "pembayaran"}
          onPageChange={onPageChange}
          onPageSizeChange={onPageSizeChange}
        />
        </div>
      </section>

      {paymentDialog?.kind === "proof" && (
        <PaymentProofDialog paymentId={paymentDialog.payment.id} onClose={() => setPaymentDialog(null)} />
      )}
      {paymentDialog?.kind === "confirm" && (
        <ConfirmPaymentDialog
          payment={paymentDialog.payment}
          onClose={() => setPaymentDialog(null)}
          onDone={() => {
            setPaymentDialog(null);
            onPaymentConfirmed();
          }}
        />
      )}
      {openBranch && license && !confirming && (
        <LicenseDetailDialog
          license={license}
          branch={openBranch}
          payment={payment}
          onRevoke={license.status === "active" ? () => setConfirming(true) : undefined}
          onClose={closeLicense}
        />
      )}
      {openBranch && license && confirming && (
        <ConfirmDialog
          title="Nonaktifkan lisensi?"
          message={`Lisensi ${openBranch.name} akan dicabut dan aplikasi kasir di cabang itu berhenti bisa dipakai sampai lisensi baru diaktifkan.`}
          confirmLabel="Nonaktifkan"
          icon={<Ban className="size-3.5" strokeWidth={1.75} />}
          onConfirm={() => {
            closeLicense();
            onRevoke(license.id);
          }}
          onCancel={() => setConfirming(false)}
        />
      )}
    </div>
  );
}
