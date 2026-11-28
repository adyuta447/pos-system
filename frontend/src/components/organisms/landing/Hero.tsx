import { ArrowRight } from "lucide-react";
import Link from "next/link";
import { buttonClass } from "@/components/atoms/Button";
import { BUSINESS_TYPES } from "@/config/landing";
import { HeroPreview } from "./HeroPreview";
import { SectionHeading } from "./SectionHeading";

export function Hero() {
  return (
    <section className="px-4 pt-16 sm:pt-20">
      <SectionHeading as="h1" tagline="POS untuk UMKM Indonesia" title="Kasir, stok, dan laporan dalam satu aplikasi">
        Gantikan buku catatan dan rekap WhatsApp dengan kasir di tablet dan dashboard yang menghubungkan semua cabang.
      </SectionHeading>

      <div className="mt-8 flex flex-wrap items-center justify-center gap-3">
        <Link href="/login" className={buttonClass({ variant: "dark", size: "lg" })}>
          Coba sekarang
          <ArrowRight className="size-4" strokeWidth={2} aria-hidden />
        </Link>
        <a href="#harga" className={buttonClass({ variant: "outline", size: "lg" })}>
          Lihat harga
        </a>
      </div>

      <div className="mx-auto mt-14 max-w-[1055px] sm:mt-16">
        <div className="tray !rounded-[24px] !p-2 sm:!p-3">
          <HeroPreview />
        </div>
      </div>

      <div className="mx-auto mt-12 max-w-[1312px] border-y border-line py-5">
        <p className="label-mono text-center text-ink-3">Cocok untuk</p>
        <ul className="mt-3 flex flex-wrap items-center justify-center gap-x-6 gap-y-2">
          {BUSINESS_TYPES.map((b) => (
            <li key={b} className="text-[15px] font-medium text-ink-2">
              {b}
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}
