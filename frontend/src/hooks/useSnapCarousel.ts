"use client";

import { useRef, useState } from "react";

export default function useSnapCarousel() {
  const ref = useRef<HTMLDivElement>(null);
  const [active, setActive] = useState(0);

  const onScroll = () => {
    const el = ref.current;
    if (!el) return;
    const middle = el.scrollLeft + el.clientWidth / 2;
    const distances = [...el.children].map((child) => {
      const card = child as HTMLElement;
      return Math.abs(card.offsetLeft + card.offsetWidth / 2 - middle);
    });
    setActive(distances.indexOf(Math.min(...distances)));
  };

  const goTo = (index: number) => {
    const el = ref.current;
    const card = el?.children[index] as HTMLElement | undefined;
    if (!el || !card) return;
    el.scrollTo({ left: card.offsetLeft - (el.clientWidth - card.offsetWidth) / 2, behavior: "smooth" });
  };

  return { ref, active, onScroll, goTo };
}
