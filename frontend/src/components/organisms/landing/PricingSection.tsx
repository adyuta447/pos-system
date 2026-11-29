"use client";

import { LandingTag } from "@/components/atoms/LandingTag";
import { PillTabs } from "@/components/molecules/PillTabs";
import { PricingCard } from "@/components/molecules/PricingCard";
import { SectionTitle } from "@/components/molecules/SectionTitle";
import { PLANS, YEARLY_DISCOUNT } from "@/config/landing";
import { usePricingBilling, type BillingPeriod } from "@/hooks/usePricingBilling";
import { revealDelay } from "@/lib/reveal";

const PERIOD_TABS = [
  { id: "monthly", label: "Bulanan" },
  {
    id: "yearly",
    label: (
      <>
        Tahunan <LandingTag>-{YEARLY_DISCOUNT * 100}%</LandingTag>
      </>
    ),
  },
];

export function PricingSection() {
  const { period, setPeriod, priceOf } = usePricingBilling();

  return (
    <section id="harga" className="scroll-mt-28 bg-white px-4 py-16 md:px-16 md:py-20">
      <SectionTitle tag="Harga" title="Harga Sederhana yang Tumbuh Bersama Usaha Anda">
        Mulai dari yang Anda butuhkan hari ini dan tingkatkan saat usaha berkembang. Tanpa biaya tersembunyi, tanpa
        pengaturan rumit, hanya paket jelas yang mendukung pertumbuhan Anda.
      </SectionTitle>

      <div className="mx-auto mt-20 flex max-w-[1312px] flex-col items-center gap-12">
        <PillTabs
          tabs={PERIOD_TABS}
          activeId={period}
          onSelect={(id) => setPeriod(id as BillingPeriod)}
          ariaLabel="Periode tagihan"
          className="reveal"
        />

        <div className="grid w-full gap-8 lg:grid-cols-3">
          {PLANS.map((plan, i) => (
            <PricingCard key={plan.name} plan={plan} price={priceOf(plan)} period={period} style={revealDelay(i)} />
          ))}
        </div>
      </div>
    </section>
  );
}
