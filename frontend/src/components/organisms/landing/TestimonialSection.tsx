"use client";

import { SectionTitle } from "@/components/molecules/SectionTitle";
import { TestimonialCard } from "@/components/molecules/TestimonialCard";
import { TESTIMONIALS } from "@/config/landing";
import { useCarousel } from "@/hooks/useCarousel";
import { cn } from "@/lib/cn";
import { revealDelay } from "@/lib/reveal";
import Image from "next/image";

const CARD_STEP = 416 + 32;
const VISIBLE_CARDS = 3;
const TRACK_ITEMS = [...TESTIMONIALS, ...TESTIMONIALS.slice(0, VISIBLE_CARDS)];
const ARROW =
  "grid size-12 cursor-pointer place-items-center rounded-full border border-lp-border bg-white transition hover:bg-lp-grey active:scale-95 disabled:cursor-not-allowed disabled:opacity-40";

export function TestimonialSection() {
  const {
    trackRef,
    onScroll,
    index,
    goTo,
    prev,
    next,
    canPrev,
    canNext,
    pauseProps,
  } = useCarousel(TESTIMONIALS.length, CARD_STEP);

  return (
    <section
      id="testimoni"
      className="scroll-mt-28 bg-white px-4 py-16 md:px-16 md:py-20"
    >
      <SectionTitle
        title="Dipakai UMKM untuk Kerja Harian"
        className="max-w-[768px]"
      >
        Cerita pemilik usaha dan admin cabang yang meninggalkan pencatatan
        manual.
      </SectionTitle>

      <div
        className="mx-auto mt-20 flex max-w-[1312px] flex-col gap-8"
        {...pauseProps}
      >
        <ul
          ref={trackRef}
          onScroll={onScroll}
          tabIndex={0}
          aria-label="Daftar testimoni"
          className="no-scrollbar flex snap-x snap-mandatory gap-8 overflow-x-auto"
        >
          {TRACK_ITEMS.map((testimonial, i) => (
            <TestimonialCard
              key={
                i < TESTIMONIALS.length
                  ? testimonial.name
                  : `${testimonial.name}-clone-${i}`
              }
              testimonial={testimonial}
              style={revealDelay(i % TESTIMONIALS.length)}
            />
          ))}
        </ul>

        <div className="flex items-center justify-between">
          <div
            className="-ml-2 flex"
            role="tablist"
            aria-label="Pilih testimoni"
          >
            {TESTIMONIALS.map((t, i) => (
              <button
                key={t.name}
                type="button"
                role="tab"
                aria-selected={i === index}
                aria-label={`Testimoni ${i + 1}`}
                onClick={() => goTo(i)}
                className="grid size-6 cursor-pointer place-items-center"
              >
                <span
                  className={cn(
                    "h-2 rounded-full transition-all duration-300",
                    i === index ? "w-5 bg-lp-text" : "w-2 bg-lp-border",
                  )}
                />
              </button>
            ))}
          </div>
          <div className="flex gap-4">
            <button
              type="button"
              aria-label="Sebelumnya"
              onClick={prev}
              disabled={!canPrev}
              className={ARROW}
            >
              <Image
                src="/landing/arrow-left.svg"
                alt=""
                width={24}
                height={24}
              />
            </button>
            <button
              type="button"
              aria-label="Berikutnya"
              onClick={next}
              disabled={!canNext}
              className={ARROW}
            >
              <Image
                src="/landing/arrow-right.svg"
                alt=""
                width={24}
                height={24}
              />
            </button>
          </div>
        </div>
      </div>
    </section>
  );
}
