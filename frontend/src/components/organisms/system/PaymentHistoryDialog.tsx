"use client";

import { useState } from "react";
import { Button } from "@/components/atoms/Button";
import { LoadState } from "@/components/molecules/LoadState";
import { Modal } from "@/components/molecules/Modal";
import type { BranchItem } from "@/data/mock";
import { useApi } from "@/hooks/useApi";
import { toPayment, type Payment } from "@/lib/api/mappers";
import { listBranchPayments } from "@/lib/api/resources";

export function PaymentHistoryDialog({ branch, onClose }: { branch: BranchItem; onClose: () => void }) {
  const { data, loading, error, reload } = useApi(`payments:${branch.id}`, async () =>
    (await listBranchPayments(branch.id)).map(toPayment),
  );
  const [copied, setCopied] = useState<{ id: string; ok: boolean } | null>(null);

  function copyKey(p: Payment) {
    navigator.clipboard.writeText(p.licenseKey).then(
      () => setCopied({ id: p.id, ok: true }),
      () => setCopied({ id: p.id, ok: false }),
    );
  }

  return (
    <Modal title={`Riwayat Pembayaran — ${branch.name}`} onClose={onClose}>
      <LoadState loading={loading} error={error} onRetry={reload} empty={data?.length === 0}>
        <ul className="divide-y divide-line-subtle text-[13px]">
          {data?.map((p) => (
            <li key={p.id} className="space-y-1 py-3">
              <p className="text-ink">
                {p.submittedAt} · {p.method} · {p.status}
              </p>
              {p.status === "Ditolak" && p.notes && <p className="text-ink-2">Alasan: {p.notes}</p>}
              {p.status === "Dikonfirmasi" && p.licenseKey && (
                <>
                  <div className="flex items-center gap-2">
                    <span className="min-w-0 flex-1 truncate font-mono text-[12px] text-ink-2">{p.licenseKey}</span>
                    {p.licenseRevoked ? (
                      <span className="text-[12px] text-ink-2">Dicabut</span>
                    ) : (
                      <>
                        <Button size="sm" variant="outline" onClick={() => copyKey(p)}>
                          Salin
                        </Button>
                        <span role="status" className="text-[12px] text-ink-2">
                          {copied?.id === p.id ? (copied.ok ? "Tersalin" : "Gagal menyalin") : ""}
                        </span>
                      </>
                    )}
                  </div>
                  {p.expiresAt && <p className="text-ink-2">Terkunci mulai {p.expiresAt}</p>}
                </>
              )}
            </li>
          ))}
        </ul>
      </LoadState>
    </Modal>
  );
}
