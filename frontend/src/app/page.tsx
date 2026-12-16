import { FaqSection } from "@/components/organisms/landing/FaqSection";
import { FeaturesSection } from "@/components/organisms/landing/FeaturesSection";
import Hero from "@/components/organisms/landing/Hero";
import { HeroBackdrop } from "@/components/organisms/landing/HeroBackdrop";
import { LandingFooter } from "@/components/organisms/landing/LandingFooter";
import { LandingNavbar } from "@/components/organisms/landing/LandingNavbar";
import PricingSection from "@/components/organisms/landing/PricingSection";
import { LandingMotion } from "@/components/organisms/landing/LandingMotion";
import { ServicesSection } from "@/components/organisms/landing/ServicesSection";
import { SolutionSection } from "@/components/organisms/landing/SolutionSection";
import SubscriptionSection from "@/components/organisms/landing/SubscriptionSection";
import { TestimonialSection } from "@/components/organisms/landing/TestimonialSection";
import "./struk.css";
import type { Metadata } from "next";
import { SITE_URL } from "@/config/landing";

const TITLE = "Bayarin | Kasir, stok, dan laporan untuk UMKM";
const DESCRIPTION =
  "Aplikasi kasir Tunai dan QRIS di tablet, stok yang berkurang otomatis, dan dashboard keuangan multi-cabang untuk warung, kedai, dan toko di Indonesia.";

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: TITLE,
  description: DESCRIPTION,
  alternates: { canonical: "/" },
  openGraph: { type: "website", siteName: "Bayarin", locale: "id_ID", title: TITLE, description: DESCRIPTION, images: ["/og.png"] },
  twitter: { card: "summary_large_image", title: TITLE, description: DESCRIPTION, images: ["/og.png"] },
};

const MOTION_FLAG = `if(!matchMedia("(prefers-reduced-motion: reduce)").matches)document.documentElement.classList.add("motion")`;

// Next.js mewajibkan default export untuk file page.
export default function LandingPage() {
  return (
    <div className="relative overflow-x-clip bg-white leading-normal">
      {/* Sebelum paint: status tersembunyi-sebelum-animasi hanya berlaku bila gerak tidak dikurangi. */}
      <script dangerouslySetInnerHTML={{ __html: MOTION_FLAG }} />
      <HeroBackdrop />
      <LandingMotion />
      <div className="relative">
        <LandingNavbar />
        <main id="main">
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
