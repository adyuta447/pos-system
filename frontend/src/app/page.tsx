import { FaqSection } from "@/components/organisms/landing/FaqSection";
import { FeaturesSection } from "@/components/organisms/landing/FeaturesSection";
import { Hero } from "@/components/organisms/landing/Hero";
import { HeroBackdrop } from "@/components/organisms/landing/HeroBackdrop";
import { LandingFooter } from "@/components/organisms/landing/LandingFooter";
import { LandingNavbar } from "@/components/organisms/landing/LandingNavbar";
import { PricingSection } from "@/components/organisms/landing/PricingSection";
import { LandingMotion } from "@/components/organisms/landing/LandingMotion";
import { ServicesSection } from "@/components/organisms/landing/ServicesSection";
import { SolutionSection } from "@/components/organisms/landing/SolutionSection";
import { SubscriptionSection } from "@/components/organisms/landing/SubscriptionSection";
import { TestimonialSection } from "@/components/organisms/landing/TestimonialSection";
import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "Bayarin — Kasir, Stok, dan Laporan untuk UMKM",
  description:
    "Aplikasi kasir Tunai dan QRIS, stok otomatis, dan dashboard multi-cabang untuk UMKM Indonesia.",
};

// Next.js mewajibkan default export untuk file page.
export default function LandingPage() {
  return (
    <div className="relative overflow-x-clip bg-white leading-normal">
      <HeroBackdrop />
      <LandingMotion />
      <div className="relative">
        <LandingNavbar />
        <main>
          <Hero />
          <SolutionSection />
          <ServicesSection />
          <FeaturesSection />
          <PricingSection />
          <SubscriptionSection />
          <TestimonialSection />
          <FaqSection />
        </main>
        <LandingFooter />
      </div>
    </div>
  );
}
