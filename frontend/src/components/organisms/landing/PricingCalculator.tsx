"use client";

import { Check, Minus, Plus } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { buttonClass } from "@/components/atoms/Button";
import { PRICE_PER_BRANCH, PRICING_POINTS } from "@/config/landing";
import { SectionHeading } from "./SectionHeading";

const rupiah = (n: number) => `Rp${n.toLocaleString("id-ID")}`;
const MAX_BRANCHES = 20;

export function PricingCalculator() {
  const [branches, setBranches] = useState(1);
  const total = branches * PRICE_PER_BRANCH;
  const stepClass =
    "grid size-9 cursor-pointer place-items-center rounded-ctrl border border-line bg-card text-ink shadow-card hover:bg-hover disabled:cursor-not-allowed disabled:opacity-40";

  return (
    <section id="harga" className="scroll-mt-24 bg-sidebar px-4 py-20 sm:py-28">
      <SectionHeading tagline="Harga" title="Satu harga, bayar per cabang">
        Tanpa paket bertingkat. Semua fitur tersedia di setiap cabang yang aktif.
      </SectionHeading>

      <div className="tray mx-auto mt-12 max-w-[880px]">
        <div className="inner-card grid gap-8 p-6 sm:p-10 md:grid-cols-[1fr_1.1fr]">
          <div className="flex flex-col">
            <p className="label-mono text-ink-3">Per cabang</p>
            <p className="mt-3 flex items-baseline gap-2">
              <span className="font-mono text-[48px] font-semibold leading-none tracking-[-0.03em] text-ink">
                {rupiah(PRICE_PER_BRANCH)}
              </span>
              <span className="text-[14px] text-ink-3">/bulan</span>
            </p>

            <div className="mt-8 rounded-ctrl bg-tray p-4">
              <p className="text-[13px] font-medium text-ink-2" id="branch-count-label">
                Jumlah cabang
              </p>
              <div className="mt-3 flex items-center gap-3" role="group" aria-labelledby="branch-count-label">
                <button
                  type="button"
                  className={stepClass}
                  onClick={() => setBranches((b) => b - 1)}
                  disabled={branches <= 1}
                  aria-label="Kurangi cabang"
                >
                  <Minus className="size-4" aria-hidden />
                </button>
                <output aria-live="polite" className="w-10 text-center font-mono text-[22px] font-semibold text-ink">
                  {branches}
                </output>
                <button
                  type="button"
                  className={stepClass}
                  onClick={() => setBranches((b) => b + 1)}
                  disabled={branches >= MAX_BRANCHES}
                  aria-label="Tambah cabang"
                >
                  <Plus className="size-4" aria-hidden />
                </button>
              </div>
              <div className="mt-4 flex items-baseline justify-between border-t border-line pt-3">
                <span className="text-[13px] text-ink-2">Total per bulan</span>
                <span className="font-mono text-[20px] font-semibold text-ink">{rupiah(total)}</span>
              </div>
            </div>

            <Link href="/login" className={buttonClass({ variant: "dark", size: "lg" }, "mt-6 w-full")}>
              Mulai sekarang
            </Link>
          </div>

          <div>
            <p className="label-mono text-ink-3">Termasuk</p>
            <ul className="mt-4 space-y-3">
              {PRICING_POINTS.map((p) => (
                <li key={p} className="flex items-center gap-3 text-[15px] text-ink">
                  <span className="grid size-5 shrink-0 place-items-center rounded-full border border-line bg-tray">
                    <Check className="size-3 text-success-ink" strokeWidth={2.5} aria-hidden />
                  </span>
                  {p}
                </li>
              ))}
            </ul>
          </div>
        </div>
      </div>
    </section>
  );
}
