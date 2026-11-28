import { FEATURES } from "@/config/landing";
import { cn } from "@/lib/cn";
import { SectionHeading } from "./SectionHeading";

export function FeatureRows() {
  return (
    <section id="fitur" className="scroll-mt-24 px-4 py-20 sm:py-28">
      <SectionHeading tagline="Fitur utama" title="Semua yang dibutuhkan untuk menjalankan toko">
        Fitur yang dipakai setiap hari oleh kasir, admin cabang, dan owner.
      </SectionHeading>

      <ul className="mx-auto mt-12 max-w-[1312px] space-y-4">
        {FEATURES.map(({ icon: Icon, eyebrow, title, body, rows }, i) => (
          <li key={title} className="tray">
            <div
              className={cn(
                "grid gap-8 rounded-card p-6 sm:p-10 lg:grid-cols-2 lg:items-center",
                i === 0 ? "bg-ink text-white" : "inner-card",
              )}
            >
              <div>
                <span
                  className={cn(
                    "label-mono inline-flex items-center gap-2 rounded-full border px-3 py-1.5",
                    i === 0 ? "border-white/15 bg-white/10 text-white/80" : "border-line bg-tray text-ink-2",
                  )}
                >
                  <Icon className="size-3.5" strokeWidth={1.75} aria-hidden />
                  {eyebrow}
                </span>
                <h3
                  className={cn(
                    "mt-4 text-[28px] font-medium leading-[1.15] tracking-[-0.02em] sm:text-[40px]",
                    i === 0 ? "text-white" : "text-ink",
                  )}
                >
                  {title}
                </h3>
                <p className={cn("mt-4 max-w-[520px] text-[16px] leading-[1.5]", i === 0 ? "text-white/70" : "text-ink-2")}>
                  {body}
                </p>
              </div>

              <div aria-hidden className={cn("rounded-tray p-[3px]", i === 0 ? "bg-white/10" : "bg-tray")}>
                <div className="rounded-card border border-line-subtle bg-card">
                  {rows.map(([label, value]) => (
                    <div
                      key={label}
                      className="flex items-center justify-between gap-4 border-b border-line-subtle px-5 py-4 last:border-0"
                    >
                      <span className="text-[14px] text-ink-2">{label}</span>
                      <span className="font-mono text-[14px] font-semibold text-ink">{value}</span>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}
