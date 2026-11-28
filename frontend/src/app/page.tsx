import type { Metadata } from "next";
import { FaqSection } from "@/components/organisms/landing/FaqSection";
import { FeatureRows } from "@/components/organisms/landing/FeatureRows";
import { Hero } from "@/components/organisms/landing/Hero";
import { LandingFooter } from "@/components/organisms/landing/LandingFooter";
import { LandingNavbar } from "@/components/organisms/landing/LandingNavbar";
import { PricingCalculator } from "@/components/organisms/landing/PricingCalculator";
import { ServicesGrid } from "@/components/organisms/landing/ServicesGrid";
import { SolutionTabs } from "@/components/organisms/landing/SolutionTabs";
import { StepsSection } from "@/components/organisms/landing/StepsSection";

export const metadata: Metadata = {
  title: "POS UMKM Indonesia — Kasir, stok, dan laporan",
  description: "Aplikasi kasir Cash dan QRIS, manajemen stok, dan dashboard multi-cabang untuk UMKM. Rp30.000 per cabang per bulan.",
};

export default function LandingPage() {
  return (
    <div className="bg-app">
      <LandingNavbar />
      <main>
        <Hero />
        <SolutionTabs />
        <ServicesGrid />
        <FeatureRows />
        <PricingCalculator />
        <StepsSection />
        <FaqSection />
      </main>
      <LandingFooter />
    </div>
  );
}
