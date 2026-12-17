import type { ReactNode } from "react";

interface BrowserFrameProps {
  url: string;
  children: ReactNode;
}

/** Bingkai jendela browser untuk pratinjau dashboard. */
export function BrowserFrame({ url, children }: BrowserFrameProps) {
  return (
    <div className="overflow-hidden rounded-[16px] border border-line bg-white shadow-window sm:rounded-[24px]">
      <div className="flex items-center gap-3 border-b border-line bg-tray px-4 py-3">
        <div className="flex gap-1.5" aria-hidden>
          <span className="size-2.5 rounded-full bg-line" />
          <span className="size-2.5 rounded-full bg-line" />
          <span className="size-2.5 rounded-full bg-line" />
        </div>
        <span className="label-mono mx-auto truncate rounded-full bg-white px-4 py-1 text-ink-2">{url}</span>
        <span className="w-[42px]" aria-hidden />
      </div>
      {children}
    </div>
  );
}
