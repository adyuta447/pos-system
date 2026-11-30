"use client";

import { useState } from "react";
import { Button } from "@/components/atoms/Button";
import { DataTable } from "@/components/molecules/DataTable";
import { LoadState } from "@/components/molecules/LoadState";
import { Panel } from "@/components/molecules/Panel";
import { Segmented } from "@/components/molecules/Segmented";
import { useApi } from "@/hooks/useApi";
import { toPayment, type Payment } from "@/lib/api/mappers";
import { listAdminPayments } from "@/lib/api/resources";
import { ConfirmPaymentDialog } from "./ConfirmPaymentDialog";
import { PaymentProofDialog } from "./PaymentProofDialog";
import { RejectPaymentDialog } from "./RejectPaymentDialog";

const TABS = { Menunggu: "pending", Dikonfirmasi: "confirmed", Ditolak: "rejected" } as const;
type Tab = keyof typeof TABS;

const COLUMNS = [
  { label: "UMKM" },
  { label: "Cabang" },
  { label: "Metode" },
  { label: "Tanggal" },
  { label: "Aksi", align: "right" as const },
];

export function PaymentsView() {
  const [tab, setTab] = useState<Tab>("Menunggu");
  const [dialog, setDialog] = useState<{ kind: "proof" | "confirm" | "reject"; payment: Payment } | null>(null);
  const { data, loading, error, reload } = useApi(`admin-payments:${tab}`, async () =>
    (await listAdminPayments(TABS[tab])).map(toPayment),
  );

  function done() {
    setDialog(null);
    reload();
  }

  return (
    <Panel
      title="PEMBAYARAN LANGGANAN"
      actions={<Segmented options={Object.keys(TABS)} value={tab} onChange={(v) => setTab(v as Tab)} />}
      bodyClassName="overflow-hidden"
    >
      <LoadState loading={loading} error={error} onRetry={reload} empty={data?.length === 0}>
        <DataTable columns={COLUMNS} minWidth="min-w-[720px]">
          {data?.map((p) => (
            <tr key={p.id} className="h-[48px] border-b border-line-subtle hover:bg-[#FAFAF8]">
              <td className="px-4 text-ink">{p.umkmName}</td>
              <td className="px-4 text-ink-2">{p.branchName}</td>
              <td className="px-4 text-ink-2">{p.method}</td>
              <td className="px-4 font-mono text-[12px] text-ink-3">{p.submittedAt}</td>
              <td className="px-4">
                <div className="flex justify-end gap-2">
                  {p.hasProof && (
                    <Button size="sm" variant="outline" onClick={() => setDialog({ kind: "proof", payment: p })}>
                      Lihat Bukti
                    </Button>
                  )}
                  {p.status === "Menunggu" && (
                    <>
                      <Button size="sm" variant="dark" onClick={() => setDialog({ kind: "confirm", payment: p })}>
                        Konfirmasi
                      </Button>
                      <Button size="sm" variant="outline" onClick={() => setDialog({ kind: "reject", payment: p })}>
                        Tolak
                      </Button>
                    </>
                  )}
                </div>
              </td>
            </tr>
          ))}
        </DataTable>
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
