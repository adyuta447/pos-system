"use client";

import { BrowserFrame } from "@/components/atoms/BrowserFrame";
import { PillLink } from "@/components/atoms/PillLink";
import { PillTabs } from "@/components/molecules/PillTabs";
import { SectionTitle } from "@/components/molecules/SectionTitle";
import { useDemoRole, type DemoRole } from "@/hooks/useDemoRole";
import { useMediaQuery } from "@/hooks/useMediaQuery";

// Panel superadmin internal tim Bayarin, tidak ditampilkan ke pengunjung.
const ROLE_TABS: { id: DemoRole; label: string }[] = [
  { id: "owner", label: "Owner" },
  { id: "branch_admin", label: "Admin Cabang" },
];

export function DemoDashboardSection() {
  const { role, select } = useDemoRole();
  // Di HP, dashboard di dalam bingkai terlalu sempit; buka layar penuh supaya tata letak mobilenya yang dipakai.
  const embedded = useMediaQuery("(min-width: 768px)");

  return (
    <section className="flex flex-col items-center gap-10 px-4 py-16 md:px-16 md:py-20">
      <SectionTitle tag="Demo Dashboard" title="Coba dashboard tanpa daftar">
        Pilih peran, lalu jelajahi penjualan, stok, dan laporan dengan data contoh. Data contoh dibuat langsung di
        browser Anda, tanpa menunggu server.
      </SectionTitle>

      <PillTabs
        tabs={ROLE_TABS}
        activeId={role ?? "owner"}
        onSelect={(id) => select(id as DemoRole)}
        ariaLabel="Peran demo"
        className="reveal"
      />

      {embedded ? (
        <div className="reveal w-full max-w-[1200px]">
          <BrowserFrame url="bayarin.id/dashboard">
            {role ? (
              // key: muat ulang saat peran berganti supaya cabang dan menu ikut berubah.
              <iframe
                key={role}
                src="/dashboard"
                title={`Demo dashboard Bayarin sebagai ${role === "owner" ? "owner" : "admin cabang"}`}
                className="block h-[760px] w-full"
              />
            ) : (
              <div className="h-[760px] bg-tray" />
            )}
          </BrowserFrame>
        </div>
      ) : (
        <PillLink href="/dashboard" className="reveal">
          Buka Dashboard
        </PillLink>
      )}
    </section>
  );
}
