// Scroll halus di SATU jam: Lenis digerakkan gsap.ticker, ScrollTrigger membaca Lenis.
// Reduced motion: scroll bawaan browser, tanpa Lenis.
import Lenis from "lenis";
import { gsap } from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { prefersReducedMotion } from "./env";

gsap.registerPlugin(ScrollTrigger);

// Tinggi navbar sticky (72px + 20px jarak atas) + ruang, supaya judul section tidak tertutup saat lompat lewat /#.
const ANCHOR_OFFSET = -110;

/** Menyalakan Lenis dan mengembalikan fungsi untuk mematikannya. */
export function initScroll() {
  if (prefersReducedMotion()) return () => {};
  const lenis = new Lenis({ lerp: 0.08, anchors: { offset: ANCHOR_OFFSET, duration: 1.4 } });
  lenis.on("scroll", ScrollTrigger.update);
  const tick = (time: number) => lenis.raf(time * 1000);
  gsap.ticker.add(tick);
  gsap.ticker.lagSmoothing(0);
  return () => {
    gsap.ticker.remove(tick);
    gsap.ticker.lagSmoothing(500, 33);
    lenis.destroy();
  };
}
