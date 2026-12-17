import { useSyncExternalStore } from "react";

// Satu pop-up demo untuk seluruh dashboard; guard di mana pun cukup memanggil openDemoNotice().
let open = false;
const listeners = new Set<() => void>();
const set = (value: boolean) => {
  open = value;
  listeners.forEach((l) => l());
};

export const openDemoNotice = () => set(true);
export const closeDemoNotice = () => set(false);

export function useDemoNotice(): boolean {
  return useSyncExternalStore(
    (l) => {
      listeners.add(l);
      return () => listeners.delete(l);
    },
    () => open,
    () => false,
  );
}
