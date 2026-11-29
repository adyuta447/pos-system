"use client";

import { PillLink } from "@/components/atoms/PillLink";
import { Wordmark } from "@/components/atoms/Wordmark";
import { LANDING_NAV } from "@/config/landing";
import { useDisclosure } from "@/hooks/useDisclosure";
import { Menu, X } from "lucide-react";
import Link from "next/link";

export function LandingNavbar() {
  const menu = useDisclosure();

  return (
    <header className="sticky top-0 z-40 px-4 pt-5 md:px-16">
      <nav
        aria-label="Navigasi utama"
        className="animate-pop-in mx-auto max-w-[1312px] rounded-[36px] border border-white/60 bg-white/40 px-4 shadow-lp-nav backdrop-blur-[10px] sm:px-6"
      >
        <div className="flex h-[72px] items-center gap-8">
          <div className="flex flex-1">
            <Link href="/" aria-label="Bayarin, beranda">
              <Wordmark />
            </Link>
          </div>

          <ul className="hidden items-center gap-8 lg:flex">
            {LANDING_NAV.map((item) => (
              <li key={item.href}>
                <a
                  href={item.href}
                  className="relative text-[16px] font-medium leading-[1.5] tracking-[-0.01em] text-lp-text after:absolute after:inset-x-0 after:-bottom-0.5 after:h-px after:origin-left after:scale-x-0 after:bg-lp-text after:transition-transform after:duration-300 hover:after:scale-x-100"
                >
                  {item.label}
                </a>
              </li>
            ))}
          </ul>

          <div className="flex flex-1 items-center justify-end gap-2">
            <PillLink
              href="/login"
              className="max-sm:px-4 max-sm:py-2 max-sm:text-[14px]"
            >
              Mulai Sekarang
            </PillLink>
            <button
              type="button"
              onClick={menu.toggle}
              aria-expanded={menu.isOpen}
              aria-controls="landing-menu"
              aria-label={menu.isOpen ? "Tutup menu" : "Buka menu"}
              className="grid size-10 cursor-pointer place-items-center rounded-full text-lp-text hover:bg-black/5 lg:hidden"
            >
              {menu.isOpen ? (
                <X className="size-5" />
              ) : (
                <Menu className="size-5" />
              )}
            </button>
          </div>
        </div>

        {menu.isOpen && (
          <ul
            id="landing-menu"
            className="animate-pop-in space-y-1 pb-4 lg:hidden"
          >
            {LANDING_NAV.map((item) => (
              <li key={item.href}>
                <a
                  href={item.href}
                  onClick={menu.close}
                  className="block rounded-2xl px-3 py-2 text-[16px] font-medium text-lp-text hover:bg-black/5"
                >
                  {item.label}
                </a>
              </li>
            ))}
          </ul>
        )}
      </nav>
    </header>
  );
}
