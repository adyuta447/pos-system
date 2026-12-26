import { useEffect, useMemo, useState } from "react";
import type { HeaderPeriod } from "@/components/molecules/DailyDatePill";
import { hasDateFilter, pageTitle, type PageId } from "@/config/nav";
import type { AuditLogItem } from "@/types";
import { periodRange } from "@/lib/api/period";
import { reportFromSummary } from "@/lib/api/mappers";
import { downloadCsv } from "@/lib/csv";
import { formatDisplayDate } from "@/lib/date";
import type { ApiUser } from "@/lib/session";
import { branchIdsInScope, inScope, readStoredScope, scopeLabel, storeScope, UMKM_SCOPE, validScope } from "@/lib/scope";
import { useAdminStore } from "./store/useAdminStore";
import { useBranchStore } from "./store/useBranchStore";
import { useCashStore } from "./store/useCashStore";
import { useFinanceStore } from "./store/useFinanceStore";
import { useProductStore } from "./store/useProductStore";
import { useSummaryStore } from "./store/useSummaryStore";
import { useTxnStore } from "./store/useTxnStore";
import type { TxnPaging } from "@/components/organisms/transactions/TransactionsTable";

const NO_LOGS: AuditLogItem[] = [];

/** Seluruh state dashboard: filter periode/cabang dan data per modul dari API. Halaman aktif datang dari URL. */
export function useDashboard(activePage: PageId, user: ApiUser) {
  const role = user.role;
  const [storedBranchId, setSelectedBranchId] = useState<string>(() => readStoredScope(role));
  const [period, setPeriod] = useState<HeaderPeriod>("Harian");
  const [selectedDate, setSelectedDate] = useState<string>(() => formatDisplayDate(new Date()));

  const branchStore = useBranchStore({ user });
  // Selama cabang dimuat, filter tersimpan belum bisa divalidasi: jangan timpa dengan "all".
  const selectedBranchId = branchStore.loading ? storedBranchId : validScope(branchStore.branches, storedBranchId);
  useEffect(() => {
    if (!branchStore.loading) storeScope(role, selectedBranchId);
  }, [role, selectedBranchId, branchStore.loading]);

  const scope = role === "branch_admin" ? (user.branch_id ?? "") : selectedBranchId;
  const umkmId =
    role === "owner" && scope.startsWith(UMKM_SCOPE)
      ? branchStore.umkms.find((u) => u.name === scope.slice(UMKM_SCOPE.length))?.id
      : undefined;
  // Admin cabang dibatasi backend ke cabangnya; owner memilih satu cabang, satu UMKM, atau semua.
  const branchId = role === "owner" && scope !== "all" && !scope.startsWith(UMKM_SCOPE) ? scope : undefined;
  const canSeeSales = role !== "superadmin";
  const range = useMemo(() => periodRange(period, selectedDate), [period, selectedDate]);

  const txnStore = useTxnStore({ range: canSeeSales ? range : null, branchId, umkmId });
  const summaryStore = useSummaryStore({ range: canSeeSales ? range : null, branchId, umkmId });
  const financeStore = useFinanceStore({ range: canSeeSales ? range : null, branchId, umkmId });
  const cash = useCashStore({ range: canSeeSales ? range : null, branchId, umkmId });
  const productStore = useProductStore();
  const adminStore = useAdminStore({ user });

  const txnPaging: TxnPaging = {
    page: txnStore.page,
    pageSize: txnStore.pageSize,
    onPageSizeChange: txnStore.setPageSize,
    totalPages: txnStore.totalPages,
    total: txnStore.total,
    onPageChange: txnStore.setPage,
    loading: txnStore.loading,
    error: txnStore.error,
    onRetry: txnStore.reload,
  };

  const scopeIds = branchIdsInScope(branchStore.branches, scope);
  const visibleBranches = branchStore.branches.filter((b) => inScope(scopeIds, b.id));
  const report = reportFromSummary(summaryStore.summary, visibleBranches, financeStore.finance);

  const view = {
    filteredTxns: txnStore.txns,
    filteredExpenses: cash.expenses,
    filteredIncomes: cash.incomes,
    filteredProducts: productStore.products,
    visibleBranches,
    report,
    // Stok belum punya API; superadmin melihat lisensi yang menunggu aktivasi.
    lowStockCount: 0,
    pendingLicenseCount: branchStore.branches.filter((b) => b.status === "Menunggu Aktivasi").length,
  };

  // shortcut: CSV memuat transaksi di halaman tabel yang sedang tampil; ekspor penuh perlu endpoint export.
  function exportCsv() {
    const header = ["No Struk", "Tanggal", "Cabang", "Kasir", "Metode", "Pesanan", "Status", "Total"];
    const rows = view.filteredTxns.map((t) => [
      t.receiptNo, t.date, t.branchName, t.cashier, t.method, t.orderType, t.status, String(t.total),
    ]);
    downloadCsv(`laporan-pos-${scope.replace(/[^a-z0-9-]+/gi, "-") || "cabang"}`, [header, ...rows]);
  }

  const headerTitle =
    activePage === "overview" ? `Selamat datang, ${user.name.split(" ")[0]}` : pageTitle(activePage, role);
  const branchName = branchStore.branches[0]?.name ?? "cabang Anda";
  const showDateFilter = hasDateFilter(activePage, role);
  const headerSubtitle = !showDateFilter
    ? undefined
    : role === "branch_admin"
      ? `Laporan penjualan dan operasional ${branchName}`
      : scope === "all"
        ? `Menampilkan data seluruh cabang (${selectedDate})`
        : `Menampilkan data ${scopeLabel(branchStore.branches, scope)} (${selectedDate})`;

  return {
    role, user, selectedBranchId, setSelectedBranchId,
    period, setPeriod, selectedDate, setSelectedDate, headerTitle, headerSubtitle, showDateFilter, exportCsv,
    view, txnPaging, branchId, umkmId, logs: NO_LOGS, branchStore, txnStore, summaryStore, financeStore, cash, productStore, adminStore,
  };
}

export type Dashboard = ReturnType<typeof useDashboard>;
