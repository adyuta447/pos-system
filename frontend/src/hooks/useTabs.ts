import { useState } from "react";

/** Tab aktif berbasis indeks untuk daftar item apa pun. */
export function useTabs<T>(items: readonly T[], initialIndex = 0) {
  const [activeIndex, setActiveIndex] = useState(initialIndex);
  return { activeIndex, activeItem: items[activeIndex], select: setActiveIndex };
}
