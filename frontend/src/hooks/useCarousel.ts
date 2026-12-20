import { useCallback, useEffect, useRef, useState, type UIEvent } from "react";

interface UseCarouselOptions {
  autoPlayMs?: number;
}

/**
 * Carousel horizontal berbasis scroll-snap dengan loop mulus (membutuhkan item kloning di akhir track)
 * dan auto-slide yang jeda saat interaksi.
 */
export function useCarousel(count: number, step: number, { autoPlayMs = 2200 }: UseCarouselOptions = {}) {
  const trackRef = useRef<HTMLUListElement>(null);
  const resetTimerRef = useRef<number | null>(null);
  const [index, setIndex] = useState(0);
  const [paused, setPaused] = useState(false);

  const clearResetTimer = useCallback(() => {
    if (resetTimerRef.current !== null) {
      window.clearTimeout(resetTimerRef.current);
      resetTimerRef.current = null;
    }
  }, []);

  useEffect(() => clearResetTimer, [clearResetTimer]);

  const goTo = useCallback(
    (next: number) => {
      clearResetTimer();
      const target = ((next % count) + count) % count;
      trackRef.current?.scrollTo({ left: target * step, behavior: "smooth" });
      setIndex(target);
    },
    [clearResetTimer, count, step],
  );

  const next = useCallback(() => {
    if (count <= 1) return;
    clearResetTimer();
    const el = trackRef.current;
    if (index >= count - 1) {
      // Scroll mulus ke kloning pertama, lalu reset instan ke 0 agar loop terasa tak terputus.
      el?.scrollTo({ left: count * step, behavior: "smooth" });
      setIndex(0);
      resetTimerRef.current = window.setTimeout(() => {
        trackRef.current?.scrollTo({ left: 0, behavior: "instant" });
      }, 500);
      return;
    }
    const target = index + 1;
    el?.scrollTo({ left: target * step, behavior: "smooth" });
    setIndex(target);
  }, [clearResetTimer, count, index, step]);

  const prev = useCallback(() => {
    if (count <= 1) return;
    clearResetTimer();
    const el = trackRef.current;
    if (index <= 0) {
      el?.scrollTo({ left: count * step, behavior: "instant" });
      setIndex(count - 1);
      window.requestAnimationFrame(() => {
        trackRef.current?.scrollTo({ left: (count - 1) * step, behavior: "smooth" });
      });
      return;
    }
    const target = index - 1;
    el?.scrollTo({ left: target * step, behavior: "smooth" });
    setIndex(target);
  }, [clearResetTimer, count, index, step]);

  useEffect(() => {
    if (paused || autoPlayMs <= 0 || count <= 1) return;
    if (typeof window !== "undefined" && window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      return;
    }
    const id = window.setInterval(next, autoPlayMs);
    return () => window.clearInterval(id);
  }, [paused, autoPlayMs, count, next]);

  return {
    trackRef,
    index,
    goTo,
    next,
    prev,
    canPrev: count > 1,
    canNext: count > 1,
    pauseProps: {
      onMouseEnter: () => setPaused(true),
      onMouseLeave: () => setPaused(false),
      onFocusCapture: () => setPaused(true),
      onBlurCapture: () => setPaused(false),
      onTouchStart: () => setPaused(true),
      onTouchEnd: () => setPaused(false),
    },
    onScroll: (e: UIEvent<HTMLElement>) => {
      if (step <= 0 || count <= 0) return;
      const raw = Math.round(e.currentTarget.scrollLeft / step);
      setIndex(((raw % count) + count) % count);
    },
  };
}
