"use client";

import { Button } from "@/components/atoms/Button";
import { StatusBadge } from "@/components/atoms/StatusBadge";
import { Modal } from "@/components/molecules/Modal";
import type { PosTxn, PosTxnStatus } from "@/types";
import { formatRupiah } from "@/lib/currency";

interface TransactionDetailDialogProps {
  txn: PosTxn;
  onClose: () => void;
  onUpdateStatus?: (id: string, status: PosTxnStatus) => void;
}

export function TransactionDetailDialog({ txn, onClose, onUpdateStatus }: TransactionDetailDialogProps) {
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
          <p className="mt-1 text-ink">{txn.itemsSummary}</p>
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
