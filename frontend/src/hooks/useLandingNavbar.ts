import { useEffect, useRef, useState } from "react";
import { gsap } from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

gsap.registerPlugin(ScrollTrigger);

/**
 * State navbar landing: latar muncul setelah halaman discroll, navbar menyingkir saat scroll ke bawah,
 * dan menu fullscreen (kunci scroll, Escape menutup, fokus pindah ke menu lalu kembali ke tombol).
 */
export function useLandingNavbar() {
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
    const io = new IntersectionObserver(([entry]) =>
      setScrolled(!entry.isIntersecting),
    );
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

  return {
    open,
    openMenu: () => setOpen(true),
    closeMenu: () => setOpen(false),
    solid: scrolled && !open,
    away: away && !open,
    sentinel,
    toggle,
    firstLink,
  };
}
