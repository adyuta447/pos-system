"use client";

import { CalendarDays } from "lucide-react";
import { usePopover } from "@/hooks/usePopover";
import { DatePicker } from "./DatePicker";

export const PERIOD_OPTIONS = ["Harian", "Mingguan", "Bulanan"] as const;
export type HeaderPeriod = (typeof PERIOD_OPTIONS)[number];

interface DailyDatePillProps {
  period?: HeaderPeriod;
  onPeriodChange?: (p: HeaderPeriod) => void;
  date: string;
  onDateChange: (d: string) => void;
}

export function DailyDatePill({ date, onDateChange }: DailyDatePillProps) {
  const { ref, active, toggle, close } = usePopover<"date">({ closeOnEscape: true });

  return (
    <div
      ref={ref}
      className="relative flex h-9 items-stretch rounded-ctrl border border-line bg-card text-[13px] shadow-card"
    >
      <button
        type="button"
        onClick={() => toggle("date")}
        className="flex cursor-pointer items-center gap-2 whitespace-nowrap rounded-ctrl px-3 hover:bg-hover"
      >
        <CalendarDays className="size-3.5 text-ink-3" />
        <span>{date}</span>
      </button>

      {active === "date" && (
        <div className="animate-pop-in absolute top-full right-0 z-50 mt-1.5">
          <DatePicker
            value={date}
            onChange={(picked) => {
              onDateChange(picked);
              close();
            }}
          />
        </div>
      )}
    </div>
  );
}
