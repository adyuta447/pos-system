"use client";

import { Check } from "lucide-react";
import { useState } from "react";
import { Segmented } from "@/components/molecules/Segmented";
import { SOLUTIONS } from "@/config/landing";
import { SectionHeading } from "./SectionHeading";

const TABS = SOLUTIONS.map((s) => s.tab);

export function SolutionTabs() {
  const [tab, setTab] = useState(TABS[0]);
  const s = SOLUTIONS.find((x) => x.tab === tab) ?? SOLUTIONS[0];

  return (
    <section id="solusi" className="scroll-mt-24 px-4 py-20 sm:py-28">
      <SectionHeading tagline="Solusi" title="Pas untuk setiap skala usaha">
        Mulai dari satu warung sampai beberapa cabang, setiap peran mendapat alat yang sesuai dengan tugasnya.
      </SectionHeading>

      <div className="mx-auto mt-12 max-w-[1312px]">
        <div className="flex justify-center overflow-x-auto">
          <Segmented options={TABS} value={tab} onChange={setTab} />
        </div>

        <div key={s.id} role="tabpanel" className="tray animate-page-in mt-8">
          <div className="inner-card grid gap-8 p-6 sm:p-10 lg:grid-cols-2 lg:items-center">
            <div>
              <p className="label-mono text-ink-3">{s.eyebrow}</p>
              <h3 className="mt-3 text-[28px] font-medium leading-[1.15] tracking-[-0.02em] text-ink sm:text-[40px]">
                {s.title}
              </h3>
              <p className="mt-4 text-[16px] leading-[1.5] text-ink-2">{s.body}</p>
            </div>
            <ul className="grid gap-2 sm:grid-cols-2">
              {s.points.map((p) => (
                <li key={p} className="flex items-center gap-3 rounded-ctrl border border-line-subtle bg-tray px-4 py-3.5">
                  <span className="grid size-6 shrink-0 place-items-center rounded-full bg-ink text-white">
                    <Check className="size-3.5" strokeWidth={2.5} aria-hidden />
                  </span>
                  <span className="text-[14px] font-medium text-ink">{p}</span>
                </li>
              ))}
            </ul>
          </div>
        </div>
      </div>
    </section>
  );
}
