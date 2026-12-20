"use client";

import "@/app/struk.css";
import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { gsap } from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { PillLink } from "@/components/atoms/PillLink";
import { Wordmark } from "@/components/atoms/Wordmark";
import { LANDING_NAV } from "@/config/landing";
import { cn } from "@/lib/cn";

gsap.registerPlugin(ScrollTrigger);

/** Teks yang bergulir naik satu baris saat hover (salinannya dari CSS, tidak dibaca pembaca layar). */
function Roll({ children }: { children: string }) {
  return (
    <span className="nav-roll">
      <span data-label={children}>{children}</span>
    </span>
  );
}

/**
 * Navbar landing. Di paling atas transparan; setelah discroll latar pill (desktop) atau bar penuh (mobile) muncul.
 * Menyingkir saat scroll ke bawah, kembali saat scroll ke atas. Di mobile menu tampil fullscreen.
 */
export function LandingNavbar() {
  const [open, setOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const [away, setAway] = useState(false);
  const sentinel = useRef<HTMLDivElement>(null);
  const toggle = useRef<HTMLButtonElement>(null);
  const firstLink = useRef<HTMLAnchorElement>(null);

  // Latar muncul begitu halaman bergeser dari paling atas.
  useEffect(() => {
    const el = sentinel.current;
    if (!el) return;
    const io = new IntersectionObserver(([entry]) => setScrolled(!entry.isIntersecting));
    io.observe(el);
    return () => io.disconnect();
  }, []);

  // Menyingkir saat membaca ke bawah, kembali saat scroll ke atas (satu jam: ScrollTrigger).
  useEffect(() => {
    const st = ScrollTrigger.create({
      start: 0,
      end: "max",
      onUpdate: (self) => setAway(self.direction === 1 && self.scroll() > 320),
    });
    return () => st.kill();
  }, []);

  // Menu fullscreen: kunci scroll halaman, Escape menutup, fokus pindah ke dalam lalu kembali ke tombol.
  useEffect(() => {
    if (!open) return;
    const html = document.documentElement;
    html.style.overflow = "hidden";
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && setOpen(false);
    document.addEventListener("keydown", onKey);
    const id = requestAnimationFrame(() => firstLink.current?.focus());
    const button = toggle.current;
    return () => {
      html.style.overflow = "";
      document.removeEventListener("keydown", onKey);
      cancelAnimationFrame(id);
      button?.focus();
    };
  }, [open]);

  const solid = scrolled && !open;

  return (
    <>
      <div ref={sentinel} aria-hidden className="pointer-events-none absolute inset-x-0 top-0 h-6" />
      <header
        className={cn(
          "sticky top-0 z-40 transition-transform duration-500 ease-[cubic-bezier(0.16,1,0.3,1)] lg:px-16 lg:pt-5",
          away && !open && "-translate-y-[130%]",
        )}
      >
        <nav
          aria-label="Navigasi utama"
          className={cn(
            "animate-pop-in mx-auto flex h-16 items-center gap-8 border px-4 transition-[max-width,background-color,border-color,box-shadow,backdrop-filter] duration-500 ease-[cubic-bezier(0.16,1,0.3,1)] sm:px-6 lg:h-[72px] lg:rounded-[36px]",
            solid
              ? "max-w-[1312px] border-transparent border-b-line-subtle bg-white/85 backdrop-blur-[12px] lg:max-w-[1140px] lg:border-white/60 lg:bg-white/70 lg:shadow-lp-nav"
              : "max-w-[1312px] border-transparent bg-transparent",
          )}
        >
          <div className="flex flex-1">
            <Link href="/" aria-label="Bayarin, beranda" className="rounded-md">
              <Wordmark />
            </Link>
          </div>

          <ul className="hidden items-center gap-8 lg:flex">
            {LANDING_NAV.map((item) => (
              <li key={item.href}>
                <a href={item.href} className="block py-1 text-[16px] font-medium tracking-[-0.01em] text-lp-text">
                  <Roll>{item.label}</Roll>
                </a>
              </li>
            ))}
          </ul>

          <div className="flex flex-1 items-center justify-end gap-2">
            <PillLink href="/login" className="max-sm:px-4 max-sm:py-2 max-sm:text-[14px]">
              <Roll>Mulai Sekarang</Roll>
            </PillLink>
            <button
              ref={toggle}
              type="button"
              onClick={() => setOpen(true)}
              aria-expanded={open}
              aria-controls="landing-menu"
              aria-label="Buka menu"
              className="group grid size-11 cursor-pointer place-items-center rounded-full text-lp-text transition-colors hover:bg-black/5 lg:hidden"
            >
              <span aria-hidden className="flex w-5 flex-col gap-[5px]">
                <span className="h-[1.5px] w-full rounded-full bg-current transition-transform duration-300 group-hover:translate-x-0.5" />
                <span className="h-[1.5px] w-3/4 self-end rounded-full bg-current transition-[width] duration-300 group-hover:w-full" />
              </span>
            </button>
          </div>
        </nav>
      </header>

      {/* Menu fullscreen (mobile): tirai hijau turun dari atas, tautan besar naik berurutan. */}
      <div
        id="landing-menu"
        role="dialog"
        aria-modal="true"
        aria-label="Menu"
        inert={!open}
        data-lenis-prevent
        className={cn(
          "fixed inset-0 z-50 flex flex-col bg-lp-primary-darkest px-4 text-white transition-[clip-path] duration-700 ease-[cubic-bezier(0.76,0,0.24,1)] sm:px-6 lg:hidden",
          open ? "[clip-path:inset(0_0_0_0)]" : "[clip-path:inset(0_0_100%_0)]",
        )}
      >
        <div className="flex h-16 items-center justify-between">
          <Wordmark onDark />
          <button
            type="button"
            onClick={() => setOpen(false)}
            aria-label="Tutup menu"
            className="grid size-11 cursor-pointer place-items-center rounded-full transition-colors hover:bg-white/10"
          >
            <span aria-hidden className="relative block size-5">
              <span className="absolute left-0 top-1/2 h-[1.5px] w-full rotate-45 rounded-full bg-current" />
              <span className="absolute left-0 top-1/2 h-[1.5px] w-full -rotate-45 rounded-full bg-current" />
            </span>
          </button>
        </div>

        <ul className="mt-6 flex flex-1 flex-col justify-center">
          {LANDING_NAV.map((item, i) => (
            <li key={item.href} className="overflow-hidden border-b border-white/10">
              <a
                ref={i === 0 ? firstLink : undefined}
                href={item.href}
                onClick={() => setOpen(false)}
                style={{ transitionDelay: open ? `${200 + i * 60}ms` : "0ms" }}
                className={cn(
                  "block py-3 text-[clamp(2rem,9vw,3.25rem)] font-semibold leading-[1.1] tracking-[-0.04em] transition-transform duration-700 ease-[cubic-bezier(0.16,1,0.3,1)] hover:text-lp-accent-light",
                  open ? "translate-y-0" : "translate-y-full",
                )}
              >
                {item.label}
              </a>
            </li>
          ))}
        </ul>

        <div
          style={{ transitionDelay: open ? "650ms" : "0ms" }}
          className={cn(
            "flex flex-wrap items-center justify-between gap-4 py-8 transition-opacity duration-500",
            open ? "opacity-100" : "opacity-0",
          )}
        >
          <a href="mailto:halo@bayarin.id" className="text-[15px] text-white/80 underline underline-offset-4">
            halo@bayarin.id
          </a>
          <PillLink href="/login" variant="white">
            Mulai Sekarang
          </PillLink>
        </div>
      </div>
    </>
  );
}
