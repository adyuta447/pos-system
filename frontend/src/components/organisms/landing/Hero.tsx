import { LandingTag } from "@/components/atoms/LandingTag";
import { PillLink } from "@/components/atoms/PillLink";
import { ClientLogoMarquee } from "@/components/molecules/ClientLogoMarquee";
import { CLIENT_LOGOS } from "@/config/landing";
import Image from "next/image";

export function Hero() {
  return (
    <section className="flex flex-col items-center bg-gradient-to-b from-transparent to-tray">
      <div className="flex w-full flex-col items-center px-4 py-16 md:px-16 md:py-20">
        <div className="animate-page-in flex w-full max-w-[950px] flex-col items-center gap-8 text-center">
          <div className="flex flex-col items-center gap-6">
            <LandingTag icon="/landing/icon-bolt.svg">
              POS untuk UMKM Indonesia
            </LandingTag>
            <h1 className="text-balance text-[44px] font-medium leading-[1.2] tracking-[-0.01em] text-lp-text sm:text-[64px] lg:text-[86px]">
              Kasir, Stok, dan Laporan Usaha dalam Satu Aplikasi
            </h1>
            <p className="max-w-[600px] text-[16px] leading-[1.5] tracking-[-0.01em] text-lp-supporting">
              Bayarin menggantikan buku catatan dan rekap WhatsApp dengan kasir
              di tablet dan dashboard yang menghubungkan semua cabang Anda.
            </p>
          </div>
          <div className="flex flex-wrap items-center justify-center gap-4">
            <PillLink href="/login">Coba Gratis</PillLink>
            <PillLink href="/login" variant="outline">
              Jadwalkan Demo
            </PillLink>
          </div>
        </div>
      </div>

      <div className="animate-page-in w-full max-w-[1055px] px-4 [animation-delay:150ms]">
        <div className="rounded-[20px] border-2 border-white bg-gradient-to-br from-switcher to-tray p-2.5 shadow-window sm:rounded-[32px] sm:p-5">
          <Image
            unoptimized
            src="/landing/hero-dashboard.webp"
            alt="Dashboard Bayarin: ringkasan penjualan seluruh cabang"
            width={2880}
            height={1920}
            priority
            className="h-auto w-full rounded-[12px] sm:rounded-[20px]"
          />
        </div>
      </div>

      <div className="w-full py-16 md:py-20">
        <ClientLogoMarquee logos={CLIENT_LOGOS} />
      </div>
    </section>
  );
}
