"use client";

import { useState } from "react";
import { LandingTag } from "@/components/atoms/LandingTag";
import { PillLink } from "@/components/atoms/PillLink";
import { FaqItem } from "@/components/molecules/FaqItem";
import { FAQS } from "@/config/landing";
import Image from "next/image";

export function FaqSection() {
  const [openIndex, setOpenIndex] = useState<number | null>(0);

  return (
    <section
      id="faq"
      className="scroll-mt-28 bg-gradient-to-b from-transparent to-lp-primary-light px-4 py-16 md:px-16 md:py-20"
    >
      <div className="mx-auto flex max-w-[768px] flex-col items-center gap-20">
        <div className="reveal flex flex-col items-center gap-4 text-center">
          <LandingTag>Bantuan &amp; Dukungan</LandingTag>
          <div className="flex flex-col items-center gap-6">
            <h2 className="text-[36px] font-medium leading-[1.2] tracking-[-0.01em] text-lp-text md:text-[48px] lg:text-[64px] lg:leading-[normal]">
              Ada Pertanyaan?
              <br />
              Kami Punya Jawabannya.
            </h2>
            <p className="flex flex-wrap items-center justify-center gap-2 text-[16px] leading-[1.5] tracking-[-0.01em] text-lp-supporting">
              Belum menemukan jawaban? Silakan
              <a
                href="#kontak"
                className="group inline-flex items-center gap-1 font-medium text-lp-text hover:underline"
              >
                Hubungi Kami
                <Image
                  src="/landing/icon-angle-right.svg"
                  alt=""
                  width={24}
                  height={24}
                  className="grayscale transition-transform group-hover:translate-x-1"
                />
              </a>
            </p>
          </div>
        </div>

        <div className="reveal w-full">
          {FAQS.map((faq, i) => (
            <FaqItem
              key={faq.question}
              faq={faq}
              isFirst={i === 0}
              isOpen={openIndex === i}
              onToggle={() => setOpenIndex((prev) => (prev === i ? null : i))}
            />
          ))}
        </div>
      </div>

      <div className="reveal mx-auto mt-20 flex max-w-[1312px] flex-col overflow-hidden rounded-[32px] bg-lp-primary lg:h-[437px] lg:flex-row">
        <div className="flex flex-1 flex-col justify-center gap-8 p-8 md:p-12">
          <div className="flex flex-col gap-6 text-white">
            <h2 className="text-[32px] font-medium tracking-[-0.01em] lg:text-[40px]">
              Mulai Catat Penjualan dengan Rapi Hari Ini
            </h2>
            <p className="text-[16px] leading-[1.5] tracking-[-0.01em] text-white/80">
              Kasir di tablet, stok otomatis, dan laporan keuangan semua cabang
              dalam satu dashboard Bayarin.
            </p>
          </div>
          <div className="flex flex-wrap gap-4">
            <PillLink href="/login" variant="outline-white">
              Jadwalkan Demo
            </PillLink>
            <PillLink href="/login" variant="white">
              Coba Gratis
            </PillLink>
          </div>
        </div>
        <div className="group relative h-[300px] overflow-hidden lg:h-full lg:w-[656px] lg:shrink-0">
          <Image
            unoptimized
            src="/landing/shot-overview.webp"
            alt="Dashboard ringkasan penjualan Bayarin"
            fill
            sizes="(min-width: 1024px) 656px, 100vw"
            className="object-cover object-left-top transition-transform duration-700 group-hover:scale-[1.03]"
          />
        </div>
      </div>
    </section>
  );
}
