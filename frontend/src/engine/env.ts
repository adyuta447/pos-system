export const prefersReducedMotion = () =>
  matchMedia("(prefers-reduced-motion: reduce)").matches;
export const isTouch = () =>
  matchMedia("(hover: none), (pointer: coarse)").matches;

// Satu kosakata easing untuk seluruh landing. Jangan membuat kurva sendiri per komponen.
export const ease = {
  out: "expo.out",
  inOut: "expo.inOut",
  soft: "power3.out",
} as const;
