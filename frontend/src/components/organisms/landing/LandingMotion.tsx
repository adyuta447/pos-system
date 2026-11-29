"use client";

import "lenis/dist/lenis.css";
import { useRevealOnScroll } from "@/hooks/useRevealOnScroll";
import { useSmoothScroll } from "@/hooks/useSmoothScroll";

/** Dipasang sekali di landing: scroll halus + animasi reveal saat elemen masuk layar. */
export function LandingMotion() {
  useSmoothScroll();
  useRevealOnScroll();
  return null;
}
