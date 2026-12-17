import { Ellipsis } from "lucide-react";
import { IconButton } from "@/components/atoms/IconButton";
import { StatusBadge } from "@/components/atoms/StatusBadge";
import type { PosTxn } from "@/types";
import { formatRupiah } from "@/lib/currency";

/** Grid kolom yang sama untuk header dan baris tabel transaksi. */
export const TXN_GRID =
  "grid grid-cols-[40px_150px_1fr_1.2fr_0.9fr_0.9fr_120px_64px] items-center px-3";

interface TransactionRowProps {
  txn: PosTxn;
  rowNumber: number;
  onOpen: () => void;
}

export function TransactionRow({ txn: t, rowNumber, onOpen }: TransactionRowProps) {
  return (
    <div
      role="row"
      onClick={onOpen}
      className={`${TXN_GRID} h-[42px] cursor-pointer border-b border-line-subtle text-[13px] transition-colors hover:bg-[#FAFAF8]`}
    >
      <span className="font-mono text-[12px] text-ink-3">{rowNumber}</span>
      <span className="font-mono text-[12.5px] text-ink-3">{t.receiptNo}</span>
      <span>
        <StatusBadge status={t.status} />
      </span>
      <span className="min-w-0 pr-2 leading-tight">
        <span className="block truncate font-medium text-ink">{t.branchName}</span>
        <span className="block truncate text-[11px] text-ink-3">{t.cashier}</span>
      </span>
      <span className="text-ink">{t.method}</span>
      <span className="text-ink-2">{t.orderType}</span>
      <span className="font-mono font-medium text-ink">{formatRupiah(t.total)}</span>
      <span
        className="flex justify-end"
        onClick={(e) => {
          e.stopPropagation();
          onOpen();
        }}
      >
        <IconButton className="!size-7 !rounded-xs2" aria-label={`Detail ${t.receiptNo}`}>
          <Ellipsis className="size-3.5" />
        </IconButton>
      </span>
    </div>
  );
}
