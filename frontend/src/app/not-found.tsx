import "./struk.css";
import type { Metadata } from "next";
import { PillLink } from "@/components/atoms/PillLink";
import { HeroBackdrop } from "@/components/organisms/landing/HeroBackdrop";

export const metadata: Metadata = {
  title: "Halaman tidak ditemukan | Bayarin",
  description: "Halaman yang Anda cari tidak ada atau sudah dipindahkan.",
};

/** 404: struk yang dibatalkan. */
export default function NotFound() {
  return (
    <div className="relative min-h-dvh shrink-0 grow overflow-x-clip bg-gradient-to-b from-white to-lp-primary-light leading-normal">
      <HeroBackdrop />
      <main
        id="main"
        className="relative grid min-h-dvh place-items-center px-4 py-16"
      >
        <div className="animate-page-in flex flex-col items-center text-[11px] sm:text-[12px]">
          {/* Struk 32 kolom yang dibatalkan, keluar dari printer yang sama dengan hero. */}
          <div className="lp-shadow relative z-0">
            <div className="lp-paper lp-struk">
              <div className="lp-paper-in px-[1.4em] pb-[2.4em] pt-[2.2em]">
                <div aria-hidden className="whitespace-pre">
                  <span className="block font-bold">
                    {"            BAYARIN             "}
                  </span>
                  <span className="block">{"-".repeat(32)}</span>
                  <span className="block">{"No    : INV-404"}</span>
                  <span className="block">{"Item  : Halaman ini"}</span>
                  <span className="block">{"-".repeat(32)}</span>
                  <span className="block font-bold">
                    {"       ** DIBATALKAN **         "}
                  </span>
                  <span className="block">{"-".repeat(32)}</span>
                </div>
                <h1 className="mt-[1.2em] max-w-[16ch] text-[1.9em] font-bold leading-[1.1]">
                  Halaman tidak ditemukan
                </h1>
                <p className="mt-[0.8em] max-w-[32ch]">
                  Halaman yang Anda cari tidak ada atau sudah dipindahkan.
                </p>
              </div>
            </div>
          </div>
          <div
            aria-hidden
            className="lp-printer relative z-10 -mt-[0.8em] w-[calc(100%+2.4em)]"
          />
          <PillLink href="/" className="mt-8">
            Kembali ke Beranda
          </PillLink>
        </div>
      </main>
    </div>
  );
}
