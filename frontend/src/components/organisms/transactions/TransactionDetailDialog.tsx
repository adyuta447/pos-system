"use client";

import { Button } from "@/components/atoms/Button";
import { StatusBadge } from "@/components/atoms/StatusBadge";
import { Modal } from "@/components/molecules/Modal";
import type { PosTxn, PosTxnDetail, PosTxnStatus } from "@/types";
import { useApi } from "@/hooks/useApi";
import { toPosTxnDetail } from "@/lib/api/mappers";
import { getTransaction } from "@/lib/api/resources";
import { formatRupiah } from "@/lib/currency";

interface TransactionDetailDialogProps {
  txn: PosTxn;
  onClose: () => void;
  onUpdateStatus?: (id: string, status: PosTxnStatus) => void;
}

export function TransactionDetailDialog({ txn, onClose, onUpdateStatus }: TransactionDetailDialogProps) {
  const detail = useApi<PosTxnDetail>(`txn-detail:${txn.id}`, async () =>
    toPosTxnDetail(await getTransaction(txn.id)),
  );
  const update = (status: PosTxnStatus) => {
    onUpdateStatus?.(txn.id, status);
    onClose();
  };
  const rows = [
    ["Kasir", txn.cashier],
    ["Jenis Pesanan", txn.orderType],
    ["Metode Pembayaran", txn.method],
  ];

  return (
    <Modal title={txn.receiptNo} onClose={onClose}>
      <p className="border-b border-line-subtle pb-3 text-[12px] text-ink-3">
        {txn.date} · {txn.createdAt} · {txn.branchName}
      </p>

      <div className="my-4 space-y-2.5 text-[13px]">
        {rows.map(([label, value]) => (
          <div key={label} className="flex justify-between">
            <span className="text-ink-3">{label}</span>
            <span className="font-medium text-ink">{value}</span>
          </div>
        ))}
        <div className="flex justify-between">
          <span className="text-ink-3">Status</span>
          <StatusBadge status={txn.status} />
        </div>
        <div className="rounded-sm2 border border-line-subtle bg-muted/40 p-3">
          <p className="text-[11.5px] font-medium text-ink-3">Rincian Item</p>
          {detail.loading && <p className="mt-1 text-[12.5px] text-ink-3">Memuat…</p>}
          {detail.error && (
            <div className="mt-1 flex items-center justify-between gap-2 text-[12.5px] text-ink-2">
              <span>{detail.error}</span>
              <button
                type="button"
                onClick={detail.reload}
                className="cursor-pointer rounded-ctrl border border-line px-2 py-0.5 text-ink hover:bg-hover"
              >
                Coba lagi
              </button>
            </div>
          )}
          {detail.data && (
            <>
              {detail.data.items.length === 0 ? (
                <p className="mt-1 text-ink-3">Tidak ada item.</p>
              ) : (
                <div className="mt-2 space-y-2">
                  {detail.data.items.map((it) => (
                    <div key={it.id}>
                      <div className="flex justify-between gap-2">
                        <span className="text-ink">{it.productName}</span>
                        <span className="font-mono text-ink">{formatRupiah(it.lineTotal)}</span>
                      </div>
                      <div className="flex justify-between gap-2 text-[11.5px] text-ink-3">
                        <span>
                          {it.qty} × {formatRupiah(it.price)}
                        </span>
                        <span>HPP/unit {it.hpp === null ? "-" : formatRupiah(it.hpp)}</span>
                      </div>
                    </div>
                  ))}
                </div>
              )}
              <div className="mt-3 space-y-1 border-t border-line-subtle pt-2 text-[12px]">
                <div className="flex justify-between">
                  <span className="text-ink-3">Ongkir</span>
                  <span className="text-ink">
                    {detail.data.deliveryFee === null ? "-" : formatRupiah(detail.data.deliveryFee)}
                  </span>
                </div>
                <div className="flex justify-between">
                  <span className="text-ink-3">Ongkir Ditagih</span>
                  <span className="text-ink">{detail.data.deliveryFeeCharged ? "Ya" : "Tidak"}</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-ink-3">Kurir</span>
                  <span className="text-ink">{detail.data.deliveryCourier || "-"}</span>
                </div>
              </div>
            </>
          )}
        </div>
        <div className="flex justify-between border-t border-line-subtle pt-2.5">
          <span className="font-medium text-ink">Total Tagihan</span>
          <span className="font-mono text-[15px] font-bold text-ink">{formatRupiah(txn.total)}</span>
        </div>
      </div>

      {onUpdateStatus && txn.status !== "Selesai" && (
        <div className="flex pt-1">
          <Button variant="dark" className="flex-1" onClick={() => update("Selesai")}>
            Tandai Selesai
          </Button>
        </div>
      )}
    </Modal>
  );
}
