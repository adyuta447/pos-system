import { SERVICES } from "@/config/landing";
import { SectionHeading } from "./SectionHeading";

export function ServicesGrid() {
  return (
    <section id="layanan" className="scroll-mt-24 bg-sidebar px-4 py-20 sm:py-28">
      <SectionHeading tagline="Layanan" title="Mendukung setiap bagian operasional toko">
        Dari transaksi di meja kasir sampai keputusan owner, semuanya memakai data yang sama.
      </SectionHeading>

      <ul className="mx-auto mt-12 grid max-w-[1312px] gap-4 sm:grid-cols-2 lg:grid-cols-4">
        {SERVICES.map(({ icon: Icon, title, body }) => (
          <li key={title} className="tray">
            <div className="inner-card flex h-full flex-col gap-4 p-6">
              <span className="grid size-10 place-items-center rounded-ctrl bg-ink text-white">
                <Icon className="size-[18px]" strokeWidth={1.75} aria-hidden />
              </span>
              <div>
                <h3 className="text-[20px] font-medium tracking-[-0.01em] text-ink">{title}</h3>
                <p className="mt-2 text-[14px] leading-[1.5] text-ink-2">{body}</p>
              </div>
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}
