import Image from "next/image";
import { PillLink } from "@/components/atoms/PillLink";
import { ClientLogoMarquee } from "@/components/molecules/ClientLogoMarquee";
import { CLIENT_LOGOS } from "@/config/landing";
import { Struk } from "./Struk";

const BARISTA = { src: "/landing/peeps/peep-barista.svg", width: 784, height: 1194 };
const FADE = "[mask-image:linear-gradient(#000_72%,transparent)]";

export default function Hero() {
  return (
    <section className="flex flex-col items-center bg-gradient-to-b from-transparent to-lp-primary-light">
      <div className="relative w-full max-w-[1440px] px-4 py-16 md:px-16 md:py-20 xl:min-h-[540px] xl:pb-12">
        <Image
          {...BARISTA}
          alt=""
          aria-hidden
          data-hero-illu
          className={`pointer-events-none absolute left-12 top-[250px] hidden w-[210px] origin-bottom -rotate-[7deg] xl:block ${FADE}`}
        />

        <div className="relative z-10 mx-auto flex w-full max-w-[880px] flex-col items-center gap-8 text-center xl:max-w-[1240px]">
          <div className="flex flex-col items-center gap-6">
            <h1
              data-split="words"
              data-intro
              className="text-pretty text-[36px] font-semibold leading-[1.12] sm:text-balance sm:leading-[1.08] tracking-[-0.03em] text-lp-text sm:text-[64px] lg:text-[84px] xl:text-[92px] xl:leading-[1.02] xl:tracking-[-0.04em]"
            >
              Kasir, Stok, dan Laporan Usaha dalam Satu Aplikasi
            </h1>
            <p data-intro className="max-w-[600px] text-[16px] leading-[1.5] tracking-[-0.01em] text-lp-supporting">
              Bayarin menggantikan buku catatan dan rekap WhatsApp dengan kasir di tablet dan dashboard yang
              menghubungkan semua cabang Anda.
            </p>
          </div>
          <div data-intro className="flex flex-wrap items-center justify-center gap-4">
            <span data-magnetic className="inline-block">
              <PillLink href="/login">Coba Gratis</PillLink>
            </span>
            <span data-magnetic className="inline-block">
              <PillLink href="/demo" variant="outline">
                Coba Demo
              </PillLink>
            </span>
          </div>
        </div>
        <div
          data-intro
          data-printer
          className="absolute bottom-20 right-24 z-0 hidden w-fit origin-bottom rotate-[7deg] flex-col items-center text-[9.5px] xl:flex"
        >
          <div className="lp-feed flex justify-center">
            <div data-struk-feed>
              <div data-struk-hang className="origin-bottom">
                <div data-struk className="lp-shadow">
                  <Struk />
                </div>
              </div>
            </div>
          </div>
          <div data-struk-slot aria-hidden className="lp-printer relative z-10 -mt-[0.8em] w-[calc(100%+2.4em)]">
            <span className="lp-led absolute bottom-[1em] right-[1.3em]" data-led />
          </div>
        </div>
      </div>

      <div data-intro data-hero-frame className="relative w-full max-w-[1055px] px-4 [perspective:1600px]">
        <Image
          {...BARISTA}
          alt=""
          aria-hidden
          className={`pointer-events-none absolute -left-2 bottom-[-5%] z-10 w-[92px] sm:w-[130px] lg:-left-14 lg:w-[170px] xl:hidden ${FADE}`}
        />
        <div
          aria-hidden
          className="lp-shadow pointer-events-none absolute -bottom-6 right-1 z-10 rotate-6 text-[4.5px] sm:-bottom-8 sm:right-0 sm:text-[6px] lg:-right-8 lg:text-[7px] xl:hidden"
        >
          <Struk />
        </div>
        <div
          data-hero-shot
          className="relative rounded-[20px] border-2 border-white bg-gradient-to-br from-lp-primary-light to-lp-accent-light p-2.5 shadow-window sm:rounded-[32px] sm:p-5"
        >
          <div className="relative">
            <Image
              unoptimized
              src="/landing/hero-dashboard.webp"
              alt="Dashboard Bayarin: ringkasan penjualan seluruh cabang, struk INV-261127-0018 di baris pertama transaksi terbaru"
              width={2880}
              height={1920}
              priority
              className="h-auto w-full rounded-[12px] sm:rounded-[20px]"
            />
            <span aria-hidden data-hit className="lp-hit hidden xl:block" />
          </div>
        </div>
      </div>

      <div className="w-full py-16 md:py-20">
        <ClientLogoMarquee logos={CLIENT_LOGOS} />
      </div>
    </section>
  );
}
