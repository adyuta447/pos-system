export const FOCUSABLE =
  'button:not([disabled]), input:not([disabled]), select, textarea, [tabindex]:not([tabindex="-1"])';

/**
 * Elemen yang difokus saat dialog dibuka. `autoFocus` React tidak cukup: saat satu dialog menggantikan
 * yang lain, cleanup dialog lama memindahkan fokus setelahnya.
 */
export function initialFocus(panel: Pick<HTMLElement, "querySelector">): HTMLElement | null {
  return (
    panel.querySelector<HTMLElement>("[data-autofocus]") ??
    panel.querySelector<HTMLElement>("input, select, textarea, button[aria-haspopup]") ??
    panel.querySelector<HTMLElement>(FOCUSABLE)
  );
}
