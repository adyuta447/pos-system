import Lenis from "lenis";
import { useEffect } from "react";

// Tinggi navbar sticky (72px + 20px jarak atas) + sedikit ruang, supaya judul section tidak tertutup.
const ANCHOR_OFFSET = -110;

/** Scroll halus berinersia (Lenis) untuk landing page. Mati bila pengguna meminta gerakan dikurangi. */
export function useSmoothScroll() {
  useEffect(() => {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;

    const lenis = new Lenis({
      lerp: 0.06,
      wheelMultiplier: 0.85,
      anchors: { offset: ANCHOR_OFFSET, duration: 1.6 },
      autoRaf: true,
    });
    return () => lenis.destroy();
  }, []);
}
