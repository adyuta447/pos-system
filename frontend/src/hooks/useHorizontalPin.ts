"use client";

import { useEffect, useRef } from "react";
import { gsap } from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { prefersReducedMotion } from "@/engine/env";

gsap.registerPlugin(ScrollTrigger);

export default function useHorizontalPin(zoomSelector: string) {
  const viewport = useRef<HTMLDivElement>(null);
  const track = useRef<HTMLOListElement>(null);

  useEffect(() => {
    const view = viewport.current;
    const list = track.current;
    if (!view || !list || prefersReducedMotion()) return;

    const ctx = gsap.context(() => {
      view.style.overflow = "visible";
      const distance = () => Math.max(0, list.scrollWidth - window.innerWidth);
      const slide = gsap.to(list, {
        x: () => -distance(),
        ease: "none",
        scrollTrigger: {
          trigger: view,
          start: "center center",
          end: () => `+=${distance()}`,
          pin: true,
          anticipatePin: 1,
          scrub: 1,
          invalidateOnRefresh: true,
        },
      });
      gsap.utils.toArray<HTMLElement>(zoomSelector, list).forEach((el) => {
        gsap.fromTo(
          el,
          { scale: 0.82, yPercent: 6 },
          {
            scale: 1,
            yPercent: 0,
            ease: "none",
            scrollTrigger: { trigger: el, containerAnimation: slide, start: "left right", end: "center center", scrub: true },
          },
        );
      });
    }, view);

    return () => {
      ctx.revert();
      view.style.overflow = "";
    };
  }, [zoomSelector]);

  return { viewport, track };
}
