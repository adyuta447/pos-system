import { ArrowRight } from "lucide-react";
import Link from "next/link";
import { buttonClass } from "@/components/atoms/Button";
import { LANDING_NAV } from "@/config/landing";
import { Wordmark } from "./Wordmark";

export function LandingFooter() {
  return (
    <footer className="px-4 pb-8">
      <div className="tray mx-auto max-w-[1312px]">
        <div className="flex flex-col items-start gap-6 rounded-card bg-ink p-8 sm:p-12 md:flex-row md:items-end md:justify-between">
          <div>
            <h2 className="max-w-[560px] text-[32px] font-medium leading-[1.15] tracking-[-0.02em] text-white sm:text-[44px]">
              Mulai catat penjualan dengan rapi hari ini
            </h2>
            <p className="mt-3 max-w-[480px] text-[16px] leading-[1.5] text-white/70">
              Rp30.000 per cabang per bulan, semua fitur sudah termasuk.
            </p>
          </div>
          <Link
            href="/login"
            className={buttonClass({ variant: "outline", size: "lg" }, "shrink-0 border-white hover:bg-white/90")}
          >
            Masuk ke dashboard
            <ArrowRight className="size-4" strokeWidth={2} aria-hidden />
          </Link>
        </div>
      </div>

      <div className="mx-auto mt-12 flex max-w-[1312px] flex-col gap-8 border-t border-line pt-8 md:flex-row md:items-start md:justify-between">
        <div className="max-w-[320px]">
          <Wordmark />
          <p className="mt-3 text-[13px] leading-[1.5] text-ink-3">
            Aplikasi kasir, stok, dan laporan keuangan untuk UMKM Indonesia.
          </p>
        </div>
        <nav aria-label="Tautan footer">
          <ul className="flex flex-wrap gap-x-6 gap-y-2">
            {LANDING_NAV.map((item) => (
              <li key={item.href}>
                <a href={item.href} className="text-[13px] text-ink-2 hover:text-ink">
                  {item.label}
                </a>
              </li>
            ))}
            <li>
              <Link href="/login" className="text-[13px] text-ink-2 hover:text-ink">
                Masuk
              </Link>
            </li>
          </ul>
        </nav>
      </div>
      <p className="mx-auto mt-8 max-w-[1312px] font-mono text-[12px] text-ink-4">© 2026 POS UMKM Indonesia</p>
    </footer>
  );
}
