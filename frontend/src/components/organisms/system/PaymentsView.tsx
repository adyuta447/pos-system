"use client";

import { useState } from "react";
import { ActionMenu } from "@/components/molecules/ActionMenu";
import { DataTable } from "@/components/molecules/DataTable";
import { LoadState } from "@/components/molecules/LoadState";
import { PaginationBar } from "@/components/molecules/PaginationBar";
import { Panel } from "@/components/molecules/Panel";
import { PaymentFilters } from "@/components/molecules/PaymentFilters";
import { useApi } from "@/hooks/useApi";
import { useDemoGuard } from "@/hooks/useDemoGuard";
import { toPayment, type Payment } from "@/lib/api/mappers";
import { listAdminPayments } from "@/lib/api/resources";
import { PAGE_SIZES, paginate } from "@/lib/paginate";
import { ALL_DATES, filterPayments, type PaymentFilter } from "@/lib/paymentFilter";
import { ConfirmPaymentDialog } from "./ConfirmPaymentDialog";
import { PaymentProofDialog } from "./PaymentProofDialog";
import { RejectPaymentDialog } from "./RejectPaymentDialog";

const COLUMNS = [
  { label: "UMKM" },
  { label: "Cabang" },
  { label: "Metode" },
  { label: "Tanggal" },
  { label: "Status" },
  { label: "Aksi", align: "right" as const },
];

const NOT_PENDING = "Hanya untuk pembayaran menunggu";

export function PaymentsView() {
  // Default "Menunggu": antrean yang perlu ditindak superadmin, seperti tab awal sebelumnya.
  const [filter, setFilter] = useState<PaymentFilter>({ status: "Menunggu", date: ALL_DATES });
  const [dialog, setDialog] = useState<{ kind: "proof" | "confirm" | "reject"; payment: Payment } | null>(null);
  const { guard } = useDemoGuard();
  const { data, loading, error, reload } = useApi("admin-payments", async () =>
    (await listAdminPayments())
      .sort((a, b) => b.created_at.localeCompare(a.created_at))
      .map(toPayment),
  );
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState<number>(PAGE_SIZES[0]);
  const matched = filterPayments(data ?? [], filter);
  const current = paginate(matched, page, pageSize);
  const rows = current.items;

  function done() {
    setDialog(null);
    reload();
  }

  return (
    <Panel title="PEMBAYARAN LANGGANAN" actions={
      <PaymentFilters
        filter={filter}
        onChange={(next) => {
          setFilter(next);
          setPage(1);
        }}
      />
    }>
      <LoadState loading={loading} error={error} onRetry={reload}>
        <DataTable columns={COLUMNS} minWidth="min-w-[760px]">
          {rows.length === 0 && (
            <tr>
              <td colSpan={COLUMNS.length} className="px-4 py-10 text-center text-ink-2">
                {data?.length ? "Tidak ada pembayaran yang cocok dengan filter." : "Belum ada pembayaran."}
              </td>
            </tr>
          )}
          {rows.map((p) => (
            <tr key={p.id} className="h-[48px] border-b border-line-subtle hover:bg-[#FAFAF8]">
              <td className="px-4 text-ink">{p.umkmName}</td>
              <td className="px-4 text-ink-2">{p.branchName}</td>
              <td className="px-4 text-ink-2">{p.method}</td>
              <td className="px-4 font-mono text-[12px] text-ink-3">{p.submittedAt}</td>
              <td className="px-4 text-ink-2">{p.status}</td>
              <td className="px-4 text-right">
                <ActionMenu
                  ariaLabel={`Aksi pembayaran ${p.umkmName} / ${p.branchName}`}
                  items={[
                    {
                      label: "Lihat Bukti",
                      onSelect: () => setDialog({ kind: "proof", payment: p }),
                      disabledReason: p.hasProof ? undefined : "Tidak ada bukti",
                    },
                    {
                      label: "Konfirmasi",
                      onSelect: guard(() => setDialog({ kind: "confirm", payment: p })),
                      disabledReason: p.status === "Menunggu" ? undefined : NOT_PENDING,
                    },
                    {
                      label: "Tolak",
                      onSelect: guard(() => setDialog({ kind: "reject", payment: p })),
                      disabledReason: p.status === "Menunggu" ? undefined : NOT_PENDING,
                    },
                  ]}
                />
              </td>
            </tr>
          ))}
        </DataTable>
        <PaginationBar
          page={current.page}
          totalPages={current.totalPages}
          total={matched.length}
          pageSize={pageSize}
          noun="pembayaran"
          onPageChange={setPage}
          onPageSizeChange={(size) => {
            setPageSize(size);
            setPage(1);
          }}
        />
      </LoadState>
      {dialog?.kind === "proof" && <PaymentProofDialog paymentId={dialog.payment.id} onClose={() => setDialog(null)} />}
      {dialog?.kind === "confirm" && (
        <ConfirmPaymentDialog payment={dialog.payment} onClose={() => setDialog(null)} onDone={done} />
      )}
      {dialog?.kind === "reject" && (
        <RejectPaymentDialog payment={dialog.payment} onClose={() => setDialog(null)} onDone={done} />
      )}
    </Panel>
  );
}
