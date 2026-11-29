import type { CSSProperties } from "react";

/** Jeda animasi reveal untuk item ke-`index` dalam satu grup. Dipakai bersama kelas `.reveal`. */
export function revealDelay(index: number): CSSProperties {
  return { "--reveal-delay": `${index * 120}ms` } as CSSProperties;
}
