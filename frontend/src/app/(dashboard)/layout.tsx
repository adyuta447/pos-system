"use client";

import { usePathname, useRouter } from "next/navigation";
import { useEffect, type ReactNode } from "react";
import { AppShell } from "@/components/organisms/layout/AppShell";
import { PageHeader } from "@/components/organisms/layout/PageHeader";
import { canAccess, homeFor, pageIdFromPath, pathFor, type PageId } from "@/config/nav";
import { useDashboard } from "@/hooks/useDashboard";
import { DashboardProvider } from "@/hooks/useDashboardContext";
import { signIn, useSession, type Session } from "@/lib/session";

export default function DashboardLayout({ children }: LayoutProps<"/">) {
  const session = useSession();
  const router = useRouter();

  // shortcut: sesi dicek di klien, pindahkan ke proxy server saat login memakai cookie dari backend.
  useEffect(() => {
    if (session === null) router.replace("/login");
  }, [session, router]);

  if (!session) return null;
  return <DashboardShell session={session}>{children}</DashboardShell>;
}

/** State dashboard tinggal di layout supaya tetap ada saat pindah halaman. */
function DashboardShell({ session, children }: { session: Session; children: ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const pageId = pageIdFromPath(pathname);
  const d = useDashboard(pageId ?? "overview", session.role);
  const allowed = pageId !== null && canAccess(d.role, pageId);

  // shortcut: role guard runs on the client only, move it server-side once roles come from a login session.
  useEffect(() => {
    if (!allowed) router.replace(pathFor(homeFor(d.role)));
  }, [allowed, d.role, router]);

  const navigate = (id: PageId) => router.push(pathFor(id));
  const { view } = d;

  return (
    <DashboardProvider value={d}>
      <AppShell
        activePage={pageId ?? homeFor(d.role)}
        onNavigate={navigate}
        role={d.role}
        onRoleChange={(role) => {
          d.changeRole(role);
          signIn({ ...session, role });
        }}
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
              onExportCsv={d.exportCsv}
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
