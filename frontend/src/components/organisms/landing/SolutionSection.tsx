"use client";

import Image from "next/image";
import { CheckItem } from "@/components/atoms/CheckItem";
import { PillTabs } from "@/components/molecules/PillTabs";
import { RevenueWidget } from "@/components/molecules/RevenueWidget";
import { SectionTitle } from "@/components/molecules/SectionTitle";
import { SOLUTIONS } from "@/config/landing";
import { useTabs } from "@/hooks/useTabs";

const TABS = SOLUTIONS.map((s, i) => ({ id: String(i), label: s.tab }));

export function SolutionSection() {
  const { activeIndex, activeItem: solution, select } = useTabs(SOLUTIONS);

  return (
    <section id="solusi" className="scroll-mt-28 bg-white px-4 py-16 md:px-16 md:py-20">
      <SectionTitle tag="Solusi" title="Pas untuk Setiap Skala Usaha">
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
                <h3 className="text-[32px] font-medium tracking-[-0.01em] lg:text-[40px]">{solution.title}</h3>
                <p className="text-[18px] leading-[1.5] text-lp-supporting">{solution.body}</p>
              </div>
            </div>
            <ul className="flex flex-col gap-4">
              {solution.points.map((point) => (
                <CheckItem key={point}>{point}</CheckItem>
              ))}
            </ul>
          </div>

          <div className="group relative h-[480px] w-full max-w-[650px] shrink-0 sm:h-[640px]">
            <div className="absolute inset-y-0 right-0 w-full overflow-hidden rounded-[32px] sm:w-[590px]">
              <Image
                src="/landing/solution-cafe.webp"
                alt="Suasana usaha kuliner"
                width={774}
                height={1161}
                className="absolute left-0 top-[-50.46%] h-[163.18%] w-[107.44%] max-w-none object-cover grayscale-[35%] transition-transform duration-700 group-hover:scale-105"
              />
            </div>
            <div className="absolute bottom-4 left-4 transition-transform duration-500 group-hover:-translate-y-2 sm:bottom-auto sm:left-0 sm:top-[367px]">
              <RevenueWidget />
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
