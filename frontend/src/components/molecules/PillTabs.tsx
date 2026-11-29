import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

interface PillTab {
  id: string;
  label: ReactNode;
}

interface PillTabsProps {
  tabs: PillTab[];
  activeId: string;
  onSelect: (id: string) => void;
  ariaLabel: string;
  className?: string;
}

/** Segmented control besar ala landing page (solusi bisnis, periode harga). */
export function PillTabs({ tabs, activeId, onSelect, ariaLabel, className }: PillTabsProps) {
  return (
    <div className={cn("max-w-full overflow-x-auto", className)}>
      <div role="tablist" aria-label={ariaLabel} className="flex h-[50px] w-max items-center rounded-2xl bg-lp-grey p-1">
        {tabs.map((tab) => {
          const active = tab.id === activeId;
          return (
            <button
              key={tab.id}
              type="button"
              role="tab"
              aria-selected={active}
              onClick={() => onSelect(tab.id)}
              className={cn(
                "flex h-full min-w-[160px] cursor-pointer items-center justify-center gap-2.5 whitespace-nowrap rounded-2xl px-6 text-[14px] leading-[1.5] transition-colors duration-200",
                active ? "bg-white font-medium text-lp-text shadow-lp-tab" : "text-lp-supporting hover:text-lp-text",
              )}
            >
              {tab.label}
            </button>
          );
        })}
      </div>
    </div>
  );
}
