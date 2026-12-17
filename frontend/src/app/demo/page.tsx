import { HeroBackdrop } from "@/components/organisms/landing/HeroBackdrop";
import { DemoDashboardSection } from "@/components/organisms/landing/DemoDashboardSection";
import { DemoKasirSection } from "@/components/organisms/landing/DemoKasirSection";
import { LandingFooter } from "@/components/organisms/landing/LandingFooter";
import { LandingMotion } from "@/components/organisms/landing/LandingMotion";
import { LandingNavbar } from "@/components/organisms/landing/LandingNavbar";
import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "Demo — Bayarin",
};

// Next.js mewajibkan default export untuk file page.
export default function DemoPage() {
  return (
    <div className="relative min-h-dvh shrink-0 grow overflow-x-clip bg-gradient-to-b from-white to-tray leading-normal">
      <HeroBackdrop />
      <LandingMotion />
      <div className="relative">
        <LandingNavbar />
        <main>
          <DemoDashboardSection />
          <DemoKasirSection />
        </main>
        <LandingFooter />
      </div>
    </div>
  );
}
