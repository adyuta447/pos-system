"use client";

import Image from "next/image";
import { CheckItem } from "@/components/atoms/CheckItem";
import { TabletFrame } from "@/components/atoms/TabletFrame";
import PillTabs from "@/components/molecules/PillTabs";
import { RevenueWidget } from "@/components/molecules/RevenueWidget";
import { SectionTitle } from "@/components/molecules/SectionTitle";
import { SOLUTIONS } from "@/config/landing";
import { useTabs } from "@/hooks/useTabs";

const TABS = SOLUTIONS.map((s, i) => ({ id: String(i), label: s.tab }));

export function SolutionSection() {
  const { activeIndex, activeItem: solution, select } = useTabs(SOLUTIONS);

  return (
    <section id="solusi" className="scroll-mt-28 bg-white px-4 py-16 md:px-16 md:py-20">
      <SectionTitle title="Pas untuk Setiap Skala Usaha">
        Dari satu warung sampai beberapa cabang, setiap peran mendapat alat yang sesuai dengan tugasnya: kasir, admin
        cabang, dan owner.
      </SectionTitle>

      <div className="reveal mx-auto mt-20 flex max-w-[1312px] flex-col items-center gap-12">
        <PillTabs
          tabs={TABS}
          activeId={String(activeIndex)}
          onSelect={(id) => select(Number(id))}
          ariaLabel="Jenis usaha"
        />

        <div key={solution.tab} role="tabpanel" className="animate-page-in flex w-full flex-col items-center gap-12 lg:flex-row">
          <div className="flex flex-1 flex-col gap-8 text-lp-text">
            <div className="flex flex-col gap-4">
              <p className="text-[16px] font-medium leading-[1.5] tracking-[-0.01em]">{solution.eyebrow}</p>
              <div className="flex flex-col gap-6">
                <h3 className="text-[32px] font-semibold tracking-[-0.01em] lg:text-[40px]">{solution.title}</h3>
                <p className="text-[18px] leading-[1.5] text-lp-supporting">{solution.body}</p>
              </div>
            </div>
            <ul className="flex flex-col gap-4">
              {solution.points.map((point) => (
                <CheckItem key={point}>{point}</CheckItem>
              ))}
            </ul>
          </div>

          <div className="group relative w-full max-w-[650px] shrink-0 pb-[170px] sm:pb-0">
            <div className="sm:ml-auto sm:w-[590px]">
              <TabletFrame>
                {/* Screenshot dashboard mode demo pada 1366×1024 (4:3), pas dengan layar bingkai tanpa terpotong. */}
                <Image
                  src="/landing/shot-overview-tablet.webp"
                  alt="Dashboard Bayarin di tablet: ringkasan penjualan semua cabang"
                  fill
                  sizes="(min-width: 640px) 560px, 92vw"
                  className="object-cover object-top"
                />
              </TabletFrame>
            </div>
            <div className="absolute bottom-0 left-4 transition-transform duration-500 group-hover:-translate-y-2 sm:-bottom-10 sm:left-0">
              <RevenueWidget />
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
