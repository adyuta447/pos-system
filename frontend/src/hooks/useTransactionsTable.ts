import { useMemo, useState } from "react";
import type { PosTxn } from "@/data/mock";
import type { TxnPaging } from "@/components/organisms/transactions/TransactionsTable";

export type TxnSortKey = "receiptNo" | "branchName" | "itemsSummary" | "status" | "method" | "orderType" | "total";

interface UseTransactionsTableProps {
  transactions: PosTxn[];
  fadeBottom: boolean;
  paging: TxnPaging;
}

const PREVIEW_LIMIT = 5;

export function useTransactionsTable({ transactions, fadeBottom, paging }: UseTransactionsTableProps) {
  const [query, setQuery] = useState("");
  const [selectedIds, setSelectedIds] = useState<string[]>([]);
  const [sortKey, setSortKey] = useState<TxnSortKey>("receiptNo");
  const [sortAsc, setSortAsc] = useState(false);
  const [detailTxn, setDetailTxn] = useState<PosTxn | null>(null);
  const [expanded, setExpanded] = useState(!fadeBottom);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    const list = transactions.filter(
      (t) => !q || [t.receiptNo, t.branchName, t.itemsSummary, t.status, t.method].some((f) => f.toLowerCase().includes(q)),
    );
    return list.sort((a, b) => {
      const [av, bv] = [a[sortKey], b[sortKey]];
      if (typeof av === "number" && typeof bv === "number") return sortAsc ? av - bv : bv - av;
      return sortAsc ? String(av).localeCompare(String(bv)) : String(bv).localeCompare(String(av));
    });
  }, [query, sortAsc, sortKey, transactions]);

  // Halaman datang dari API; pencarian dan urutan berlaku pada transaksi di halaman yang dimuat.
  const showBlurredPreview = fadeBottom && !expanded && filtered.length > PREVIEW_LIMIT;
  const visibleRows = showBlurredPreview ? filtered.slice(0, PREVIEW_LIMIT) : filtered;
  const start = (paging.page - 1) * paging.pageSize;
  const allSelected = visibleRows.length > 0 && visibleRows.every((t) => selectedIds.includes(t.id));

  function toggleSort(key: TxnSortKey) {
    if (sortKey === key) setSortAsc((v) => !v);
    else {
      setSortKey(key);
      setSortAsc(true);
    }
  }

  function setExpandedAndReset(next: boolean) {
    setExpanded(next);
    paging.onPageChange(1);
  }

  return {
    query,
    changeQuery: (v: string) => {
      setQuery(v);
    },
    sortKey,
    toggleSort,
    filtered,
    visibleRows,
    showBlurredPreview,
    showPagination: (!fadeBottom || expanded) && paging.total > 0,
    total: paging.total,
    page: paging.page,
    totalPages: paging.totalPages,
    setPage: paging.onPageChange,
    startItem: transactions.length === 0 ? 0 : start + 1,
    endItem: start + transactions.length,
    expand: () => setExpandedAndReset(true),
    collapse: () => setExpandedAndReset(false),
    allSelected,
    isSelected: (id: string) => selectedIds.includes(id),
    toggleAll: () => setSelectedIds(allSelected ? [] : visibleRows.map((t) => t.id)),
    toggleOne: (id: string) =>
      setSelectedIds((prev) => (prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id])),
    detailTxn,
    openDetail: setDetailTxn,
    closeDetail: () => setDetailTxn(null),
  };
}
