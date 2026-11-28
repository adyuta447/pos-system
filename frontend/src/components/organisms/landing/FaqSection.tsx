import { Plus } from "lucide-react";
import { FAQS } from "@/config/landing";
import { SectionHeading } from "./SectionHeading";

export function FaqSection() {
  return (
    <section id="faq" className="scroll-mt-24 px-4 pb-20 sm:pb-28">
      <SectionHeading tagline="Bantuan" title="Pertanyaan yang sering diajukan" />

      <div className="mx-auto mt-12 max-w-[760px] divide-y divide-line border-y border-line">
        {FAQS.map((f, i) => (
          <details key={f.q} name="faq" open={i === 0} className="group py-5">
            <summary className="flex cursor-pointer list-none items-center justify-between gap-4 text-[16px] font-medium text-ink sm:text-[18px] [&::-webkit-details-marker]:hidden">
              {f.q}
              <Plus
                className="size-4 shrink-0 text-ink-3 transition-transform duration-150 group-open:rotate-45"
                aria-hidden
              />
            </summary>
            <p className="mt-3 pr-8 text-[15px] leading-[1.5] text-ink-2">{f.a}</p>
          </details>
        ))}
      </div>
    </section>
  );
}
