import { STEPS } from "@/config/landing";
import { SectionHeading } from "./SectionHeading";

export function StepsSection() {
  return (
    <section className="px-4 py-20 sm:py-28">
      <SectionHeading tagline="Cara mulai" title="Dari daftar sampai transaksi pertama" />

      <ol className="mx-auto mt-12 grid max-w-[1312px] gap-4 sm:grid-cols-2 lg:grid-cols-4">
        {STEPS.map((s, i) => (
          <li key={s.title} className="tray">
            <div className="inner-card h-full p-6">
              <span className="font-mono text-[13px] font-medium text-ink-4">{String(i + 1).padStart(2, "0")}</span>
              <h3 className="mt-6 text-[20px] font-medium tracking-[-0.01em] text-ink">{s.title}</h3>
              <p className="mt-2 text-[14px] leading-[1.5] text-ink-2">{s.body}</p>
            </div>
          </li>
        ))}
      </ol>
    </section>
  );
}
