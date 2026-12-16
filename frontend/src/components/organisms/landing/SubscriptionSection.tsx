"use client";

import { SectionTitle } from "@/components/molecules/SectionTitle";
import StepCard from "@/components/molecules/StepCard";
import { SUBSCRIPTION_STEPS } from "@/config/landing";
import useHorizontalPin from "@/hooks/useHorizontalPin";

export default function SubscriptionSection() {
  const { viewport, track } = useHorizontalPin("[data-step-illu]");

  return (
    <section id="langganan" className="scroll-mt-28 overflow-hidden bg-white py-16 md:py-20">
      <div className="px-4 md:px-16">
        <SectionTitle title="Satu Kode Akses untuk Setiap Cabang">
          Aplikasi kasir hanya bisa dipakai dengan kode akses (license key) yang diaktifkan oleh admin kami setelah
          pembayaran langganan cabang dikonfirmasi.
        </SectionTitle>
      </div>

      <div ref={viewport} className="mt-12 snap-x snap-mandatory overflow-x-auto [scrollbar-width:none] lg:mt-16">
        <ol ref={track} className="flex w-max gap-4 px-4 md:px-16 lg:gap-6 lg:px-[max(4rem,calc((100vw-1312px)/2))]">
          {SUBSCRIPTION_STEPS.map((step, index) => (
            <StepCard key={step.title} step={step} number={index + 1} />
          ))}
        </ol>
      </div>
    </section>
  );
}
