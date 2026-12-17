import { ChevronsUpDown } from "lucide-react";
import type { TxnSortKey } from "@/hooks/useTransactionsTable";
import { TXN_GRID } from "./TransactionRow";

interface TransactionsHeadRowProps {
  sortKey: TxnSortKey;
  onSort: (key: TxnSortKey) => void;
}

const COLS: { key: TxnSortKey; label: string }[] = [
  { key: "receiptNo", label: "NO. STRUK" },
  { key: "status", label: "STATUS" },
  { key: "branchName", label: "UMKM / CABANG" },
  { key: "method", label: "METODE" },
  { key: "orderType", label: "PESANAN" },
  { key: "total", label: "TOTAL" },
];

export function TransactionsHeadRow({ sortKey, onSort }: TransactionsHeadRowProps) {
  return (
    <div className={`${TXN_GRID} label-mono h-9 border-b border-line-subtle bg-[#F8F7F5] !text-[11px] text-ink-3`} role="row">
      <span>NO</span>
      {COLS.map((c) => (
        <button
          key={c.key}
          type="button"
          onClick={() => onSort(c.key)}
          className="flex cursor-pointer items-center gap-1 text-left hover:text-ink"
        >
          {c.label}
          <ChevronsUpDown className={`size-3 ${sortKey === c.key ? "text-ink" : "text-ink-4"}`} />
        </button>
      ))}
      <span className="text-right">AKSI</span>
    </div>
  );
}
