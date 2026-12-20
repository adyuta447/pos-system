"use client";

import { useRef, useState } from "react";
import { gsap } from "gsap";
import { prefersReducedMotion } from "@/engine/env";

export const FLIP_SECONDS = 0.9;

export default function useFlip() {
  const ref = useRef<HTMLDivElement>(null);
  const [flipped, setFlipped] = useState(false);

  const toggle = () => {
    const next = !flipped;
    setFlipped(next);
    gsap.to(ref.current, {
      rotateY: next ? 180 : 0,
      duration: prefersReducedMotion() ? 0 : FLIP_SECONDS,
      ease: "power3.inOut",
    });
  };

  return { ref, flipped, toggle };
}
