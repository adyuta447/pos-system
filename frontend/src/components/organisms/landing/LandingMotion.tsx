"use client";

import "lenis/dist/lenis.css";
import { useLandingMotion } from "@/hooks/useLandingMotion";

/** Pemasang animasi landing dan demo; seluruh logikanya ada di useLandingMotion. */
export function LandingMotion() {
  useLandingMotion();
  return null;
}
