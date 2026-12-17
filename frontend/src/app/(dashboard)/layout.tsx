"use client";

import { usePathname, useRouter } from "next/navigation";
import { useCallback, useEffect, useState, type ReactNode } from "react";
import { OwnerBranchFilter } from "@/components/molecules/OwnerBranchFilter";
import { AppShell } from "@/components/organisms/layout/AppShell";
import { DemoNoticeDialog } from "@/components/organisms/layout/DemoNoticeDialog";
import { PageHeader } from "@/components/organisms/layout/PageHeader";
import { canAccess, canAccessPath, homeFor, pageIdFromPath, pathFor, type PageId } from "@/config/nav";
import { useDashboard } from "@/hooks/useDashboard";
import { DashboardProvider } from "@/hooks/useDashboardContext";
import { useMockDataMode } from "@/hooks/useMockDataMode";
import { fetchMe } from "@/lib/api/auth";
import { isSessionInvalid } from "@/lib/api/client";
import { getToken, signIn, signOut, useSession, type Session } from "@/lib/session";

export default function DashboardLayout({ children }: LayoutProps<"/">) {
  const session = useSession();
  const router = useRouter();

  // shortcut: sesi dicek di klien, pindahkan ke proxy server saat login memakai cookie dari backend.
  useEffect(() => {
    if (session === null) router.replace("/login");
  }, [session, router]);

  // Token tersimpan bisa sudah kedaluwarsa atau akunnya dinonaktifkan: cek ke API sebelum dashboard tampil.
  // 401 ditangani interceptor (logout ke /login); galat lain ditampilkan dengan tombol coba lagi.
  const [verified, setVerified] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const token = session?.accessToken;
  const verify = useCallback(() => {
    if (!token) return;
    fetchMe()
      .then((user) => {
        // Token bisa berganti (tab lain) selama request berjalan: jangan tulis ulang sesi lama.
        if (session && getToken() === token) signIn({ ...session, user });
        setVerified(true);
      })
      .catch((err: Error) => (isSessionInvalid(err) ? signOut() : setError(err.message)));
    // eslint-disable-next-line react-hooks/exhaustive-deps -- cek ulang hanya saat token berganti
  }, [token]);
  useEffect(verify, [verify]);

  if (!session) return null;
  if (!verified) {
    return (
      <div className="grid min-h-dvh place-items-center text-[14px] text-ink-3">
        {error ? (
          <div className="flex flex-col items-center gap-3">
            <p role="alert">{error}</p>
            <div className="flex gap-2">
              <button type="button" onClick={() => { setError(null); verify(); }} className="rounded-ctrl border border-line px-3 py-1.5 text-ink hover:bg-hover">
                Coba lagi
              </button>
              <button type="button" onClick={signOut} className="rounded-ctrl px-3 py-1.5 text-ink-2 hover:bg-hover hover:text-ink">
                Logout
              </button>
            </div>
          </div>
        ) : (
          <p>Memuat…</p>
        )}
      </div>
    );
  }
  return <DashboardShell session={session}>{children}</DashboardShell>;
}

/** State dashboard tinggal di layout supaya tetap ada saat pindah halaman. */
function DashboardShell({ session, children }: { session: Session; children: ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const pageId = pageIdFromPath(pathname);
  const d = useDashboard(pageId ?? "overview", session.user);
  const mockData = useMockDataMode();
  const allowed = canAccessPath(d.role, pathname, mockData);

  // shortcut: role guard runs on the client only, move it server-side once roles come from a login session.
  useEffect(() => {
    if (!allowed) router.replace(pathFor(homeFor(d.role, mockData)));
  }, [allowed, d.role, mockData, router]);

  const navigate = (id: PageId) => router.push(pathFor(id));
  const { view } = d;

  return (
    <DashboardProvider value={d}>
      <DemoNoticeDialog />
      <AppShell
        activePage={pageId ?? homeFor(d.role, mockData)}
        onNavigate={navigate}
        role={d.role}
        branches={d.branchStore.branches}
        selectedBranchId={d.selectedBranchId}
        onBranchChange={d.setSelectedBranchId}
        // Notifications and palette results only offer pages this role can open.
        transactions={canAccess(d.role, "transactions") ? view.filteredTxns : []}
        lowStockCount={canAccess(d.role, "products") ? view.lowStockCount : 0}
        pendingLicenseCount={view.pendingLicenseCount}
      >
        {allowed && (
          <>
            <PageHeader
              title={d.headerTitle}
              subtitle={d.headerSubtitle}
              period={d.period}
              onPeriodChange={d.setPeriod}
              date={d.selectedDate}
              onDateChange={d.setSelectedDate}
              showDateFilter={d.showDateFilter}
              onExportCsv={d.exportCsv}
              action={d.role === "owner" && d.showDateFilter ? <OwnerBranchFilter /> : undefined}
            />
            <div key={pathname} className="animate-page-in">
              {children}
            </div>
          </>
        )}
      </AppShell>
    </DashboardProvider>
  );
}
