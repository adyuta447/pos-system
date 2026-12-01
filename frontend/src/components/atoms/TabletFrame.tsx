import type { ReactNode } from "react";

interface TabletFrameProps {
  children: ReactNode;
}

/** Bingkai iPad lanskap (rasio 4:3) untuk pratinjau aplikasi kasir. */
export function TabletFrame({ children }: TabletFrameProps) {
  return (
    <div className="rounded-[28px] bg-ink p-3 shadow-window sm:rounded-[44px] sm:p-5">
      <div className="relative aspect-[4/3] overflow-hidden rounded-[18px] bg-tray sm:rounded-[26px]">{children}</div>
    </div>
  );
}
