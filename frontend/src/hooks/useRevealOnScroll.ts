import { useEffect } from "react";

const PENDING = ".reveal:not(.is-visible)";

/** Menambahkan `is-visible` ke setiap `.reveal` di halaman saat elemennya masuk layar. */
export function useRevealOnScroll() {
  useEffect(() => {
    if (!("IntersectionObserver" in window)) {
      document.querySelectorAll(PENDING).forEach((el) => el.classList.add("is-visible"));
      return;
    }
    const io = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (!entry.isIntersecting) continue;
          entry.target.classList.add("is-visible");
          io.unobserve(entry.target);
        }
      },
      { rootMargin: "0px 0px -10% 0px" },
    );
    const observeAll = () => document.querySelectorAll(PENDING).forEach((el) => io.observe(el));
    observeAll();
    // Elemen yang di-mount ulang (Fast Refresh, render ulang klien) kehilangan is-visible; amati lagi.
    const mo = new MutationObserver(observeAll);
    mo.observe(document.body, { childList: true, subtree: true });
    return () => {
      io.disconnect();
      mo.disconnect();
    };
  }, []);
}
