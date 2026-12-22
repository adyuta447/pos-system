// Scroll halus di SATU jam: Lenis digerakkan gsap.ticker, ScrollTrigger membaca Lenis.
// Reduced motion: scroll bawaan browser, tanpa Lenis.
import Lenis from "lenis";
import { gsap } from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { prefersReducedMotion } from "./env";

gsap.registerPlugin(ScrollTrigger);

const ANCHOR_OFFSET = -110;

export function initScroll() {
  if (prefersReducedMotion()) return () => {};
  const lenis = new Lenis({
    lerp: 0.045,
    wheelMultiplier: 0.7,
    anchors: { offset: ANCHOR_OFFSET, duration: 2.2 },
  });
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
