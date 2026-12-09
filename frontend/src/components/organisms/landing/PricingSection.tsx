"use client";

import CarouselDots from "@/components/atoms/CarouselDots";
import PillTabs from "@/components/molecules/PillTabs";
import PricingCard from "@/components/molecules/PricingCard";
import { SectionTitle } from "@/components/molecules/SectionTitle";
import { PLANS, YEARLY_DISCOUNT } from "@/config/landing";
import { usePricingBilling, type BillingPeriod } from "@/hooks/usePricingBilling";
import useSnapCarousel from "@/hooks/useSnapCarousel";
import { revealDelay } from "@/lib/reveal";

const PERIOD_TABS = [
  { id: "monthly", label: "Bulanan" },
  { id: "yearly", label: `Tahunan (hemat ${YEARLY_DISCOUNT * 100}%)` },
];

const PLAN_LABELS = PLANS.map((plan) => `Lihat paket ${plan.name}`);

export default function PricingSection() {
  const { period, setPeriod, priceOf } = usePricingBilling();
  const { ref: carouselRef, active, onScroll, goTo } = useSnapCarousel();

  return (
    <section id="harga" className="scroll-mt-28 bg-white px-4 py-16 md:px-16 md:py-20">
      <SectionTitle title="Harga Sederhana yang Tumbuh Bersama Usaha Anda">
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

        <div
          ref={carouselRef}
          onScroll={onScroll}
          className="-mx-4 flex w-[calc(100%+2rem)] snap-x snap-mandatory gap-4 overflow-x-auto px-4 py-2 [scrollbar-width:none] md:-mx-16 md:w-[calc(100%+8rem)] md:px-16 lg:mx-0 lg:grid lg:w-full lg:grid-cols-3 lg:gap-8 lg:overflow-visible lg:p-0"
        >
          {PLANS.map((plan, index) => (
            <PricingCard key={plan.name} plan={plan} price={priceOf(plan)} period={period} style={revealDelay(index)} />
          ))}
        </div>

        <CarouselDots labels={PLAN_LABELS} active={active} onSelect={goTo} className="-mt-6 lg:hidden" />
      </div>
    </section>
  );
}
