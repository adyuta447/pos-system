import { useEffect, useState } from "react";
import type { HeaderPeriod } from "@/components/molecules/DailyDatePill";
import { PAGE_TITLES, type PageId } from "@/config/nav";
import { downloadCsv } from "@/lib/csv";
import type { ApiUser } from "@/lib/session";
import { readStoredScope, scopeLabel, storeScope, validScope } from "@/lib/scope";
import { useAdminStore } from "./store/useAdminStore";
import { useAuditLog } from "./store/useAuditLog";
import { useBranchStore } from "./store/useBranchStore";
import { useCashStore } from "./store/useCashStore";
import { useDashboardScope } from "./store/useDashboardScope";
import { useProductStore } from "./store/useProductStore";
import { useTxnStore } from "./store/useTxnStore";

/** Seluruh state dashboard: peran, filter, dan data per modul. Halaman aktif datang dari URL. */
export function useDashboard(activePage: PageId, user: ApiUser) {
  const role = user.role;
  const [storedBranchId, setSelectedBranchId] = useState<string>(() => readStoredScope(role));
  const [period, setPeriod] = useState<HeaderPeriod>("Harian");
  const [selectedDate, setSelectedDate] = useState<string>("27 Nov 2026");

  const audit = useAuditLog({ role, actorName: user.name });
  const { appendLog } = audit;
  const branchStore = useBranchStore({ appendLog });
  const txnStore = useTxnStore({ appendLog });
  const cash = useCashStore({ appendLog });
  const productStore = useProductStore({ appendLog });
  const adminStore = useAdminStore({ appendLog, branches: branchStore.branches });
  const selectedBranchId = validScope(branchStore.branches, storedBranchId);

  useEffect(() => storeScope(role, selectedBranchId), [role, selectedBranchId]);

  const scope = role === "branch_admin" ? (user.branch_id ?? "") : selectedBranchId;
  const view = useDashboardScope({
    scope,
    selectedDate,
    branches: branchStore.branches,
    txns: txnStore.txns,
    expenses: cash.expenses,
    incomes: cash.incomes,
    products: productStore.products,
  });

  function exportCsv() {
    const header = ["No Struk", "Tanggal", "Cabang", "Kasir", "Item", "Metode", "Pesanan", "Status", "Total"];
    const rows = view.filteredTxns.map((t) => [
      t.receiptNo, t.date, t.branchName, t.cashier, t.itemsSummary, t.method, t.orderType, t.status, String(t.total),
    ]);
    downloadCsv(`laporan-pos-${scope.replace(/[^a-z0-9-]+/gi, "-")}`, [header, ...rows]);
  }

  const headerTitle =
    activePage === "overview" ? `Selamat datang, ${user.name.split(" ")[0]}` : PAGE_TITLES[activePage];
  const headerSubtitle =
    role === "branch_admin"
      ? "Laporan penjualan dan operasional cabang Anda"
      : scope === "all"
        ? `Menampilkan data seluruh cabang (${period}, ${selectedDate})`
        : `Menampilkan data ${scopeLabel(branchStore.branches, scope)} (${period}, ${selectedDate})`;

  return {
    role, selectedBranchId, setSelectedBranchId,
    period, setPeriod, selectedDate, setSelectedDate, headerTitle, headerSubtitle, exportCsv,
    view, logs: audit.logs, branchStore, txnStore, cash, productStore, adminStore,
  };
}

export type Dashboard = ReturnType<typeof useDashboard>;
