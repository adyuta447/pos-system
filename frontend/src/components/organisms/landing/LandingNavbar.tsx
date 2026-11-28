"use client";

import { Menu, X } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { buttonClass } from "@/components/atoms/Button";
import { LANDING_NAV } from "@/config/landing";
import { Wordmark } from "./Wordmark";

export function LandingNavbar() {
  const [open, setOpen] = useState(false);

  return (
    <header className="sticky top-0 z-40 px-4 pt-4">
      <nav
        aria-label="Navigasi utama"
        className="mx-auto max-w-[1312px] rounded-tray border border-white bg-tray/90 p-[3px] shadow-[0_0_0_1px_var(--line-subtle),0_10px_28px_rgba(17,17,16,0.06)] backdrop-blur"
      >
        <div className="flex h-14 items-center justify-between gap-2 rounded-card border border-line-subtle bg-card/95 px-3 sm:gap-4 sm:px-4">
          <Link href="/" aria-label="POS UMKM, beranda">
            <Wordmark />
          </Link>

          <ul className="hidden items-center gap-1 md:flex">
            {LANDING_NAV.map((item) => (
              <li key={item.href}>
                <a href={item.href} className="rounded-sm2 px-3 py-1.5 text-[13px] text-ink-2 hover:bg-hover hover:text-ink">
                  {item.label}
                </a>
              </li>
            ))}
          </ul>

          <div className="flex items-center gap-2">
            <Link href="/login" className={buttonClass({ variant: "ghost" }, "max-sm:hidden")}>
              Masuk
            </Link>
            <Link href="/login" className={buttonClass({ variant: "dark" }, "whitespace-nowrap")}>
              <span className="sm:hidden">Masuk</span>
              <span className="hidden sm:inline">Coba sekarang</span>
            </Link>
            <button
              type="button"
              onClick={() => setOpen((v) => !v)}
              aria-expanded={open}
              aria-controls="landing-menu"
              aria-label={open ? "Tutup menu" : "Buka menu"}
              className="grid size-9 cursor-pointer place-items-center rounded-ctrl text-ink-2 hover:bg-hover md:hidden"
            >
              {open ? <X className="size-4" /> : <Menu className="size-4" />}
            </button>
          </div>
        </div>

        {open && (
          <ul id="landing-menu" className="animate-pop-in space-y-0.5 px-2 pb-2 pt-2 md:hidden">
            {LANDING_NAV.map((item) => (
              <li key={item.href}>
                <a
                  href={item.href}
                  onClick={() => setOpen(false)}
                  className="block rounded-sm2 px-3 py-2 text-[14px] text-ink-2 hover:bg-hover hover:text-ink"
                >
                  {item.label}
                </a>
              </li>
            ))}
            <li>
              <Link href="/login" className="block rounded-sm2 px-3 py-2 text-[14px] text-ink-2 hover:bg-hover hover:text-ink">
                Masuk
              </Link>
            </li>
          </ul>
        )}
      </nav>
    </header>
  );
}
