"use client";

import { CalendarDays, ChevronDown } from "lucide-react";
import { DatePicker } from "@/components/molecules/DatePicker";
import { Select } from "@/components/molecules/Select";
import { usePopover } from "@/hooks/usePopover";
import { PAYMENT_STATUS_OPTIONS, type PaymentFilter } from "@/lib/paymentFilter";

const STATUS = PAYMENT_STATUS_OPTIONS.map((s) => ({ value: s, label: s === "Semua" ? "Semua status" : s }));

export function UmkmPaymentFilters({ filter, onChange }: { filter: PaymentFilter; onChange: (filter: PaymentFilter) => void }) {
  const { ref, active, toggle, close } = usePopover<"date">({ closeOnEscape: true });

  return (
    <div className="flex flex-wrap items-center gap-2">
      <div ref={ref} className="relative">
        <button
          type="button"
          onClick={() => toggle("date")}
          aria-expanded={active === "date"}
          aria-label={`Filter tanggal pembayaran: ${filter.date}`}
          className="flex h-8 cursor-pointer items-center gap-2 whitespace-nowrap rounded-ctrl border border-line bg-card px-2.5 text-[12px] text-ink shadow-card hover:bg-hover"
        >
          <CalendarDays className="size-3.5 text-ink-3" />
          {filter.date}
          <ChevronDown className="size-3.5 text-ink-3" />
        </button>
        {active === "date" && (
          <div className="animate-pop-in absolute top-full left-0 z-50 mt-1.5 sm:right-0 sm:left-auto">
            <DatePicker
              value={filter.date}
              onChange={(date) => {
                onChange({ ...filter, date });
                // Rentang baru lengkap setelah tanggal akhir dipilih; jangan tutup di tanggal awal.
                if (date.includes(" - ")) close();
              }}
            />
          </div>
        )}
      </div>
      <Select
        ariaLabel="Filter status pembayaran"
        size="sm"
        className="w-40"
        value={filter.status}
        options={STATUS}
        onChange={(status) => onChange({ ...filter, status })}
      />
    </div>
  );
}
