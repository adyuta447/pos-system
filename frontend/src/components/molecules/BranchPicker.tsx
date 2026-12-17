"use client";

import { Check, ChevronDown, ChevronRight, History, Search } from "lucide-react";
import type { BranchStatus } from "@/data/mock";
import { useBranchPicker, type PickerOption } from "@/hooks/useBranchPicker";
import { cn } from "@/lib/cn";

const STATUS_DOT: Record<BranchStatus, string> = {
  Aktif: "bg-success",
  "Menunggu Aktivasi": "bg-warning",
  Nonaktif: "bg-neutralstatus",
};

interface PickerRowProps {
  option: PickerOption;
  selected: boolean;
  active: boolean;
  onSelect: (value: string) => void;
  onHover: (value: string) => void;
}

function PickerRow({ option, selected, active, onSelect, onHover }: PickerRowProps) {
  return (
    <button
      type="button"
      role="option"
      aria-selected={selected}
      onClick={() => onSelect(option.value)}
      onMouseEnter={() => onHover(option.value)}
      className={cn(
        "flex w-full cursor-pointer items-center gap-2 rounded-sm2 px-2.5 py-1.5 text-left text-[12.5px] transition-colors",
        active ? "bg-hover text-ink" : "text-ink-2",
      )}
    >
      {option.status && (
        <span className={cn("size-1.5 shrink-0 rounded-full", STATUS_DOT[option.status])} aria-label={option.status} />
      )}
      <span className={cn("min-w-0 flex-1 truncate", selected && "font-medium text-ink")}>{option.label}</span>
      {option.hint && <span className="shrink-0 text-[11.5px] text-ink-3">{option.hint}</span>}
      {selected && <Check className="size-3.5 shrink-0 text-ink" aria-hidden />}
    </button>
  );
}

interface BranchPickerProps {
  options: PickerOption[];
  allOption: PickerOption;
  value: string;
  onChange: (value: string) => void;
  ariaLabel: string;
  recentKey: string;
  searchPlaceholder: string;
}

/**
 * Pemilih cabang/UMKM yang menyesuaikan jumlah pilihan: daftar biasa bila sedikit,
 * plus pencarian, "terakhir dipilih", dan grup yang bisa dilipat bila banyak.
 */
export function BranchPicker(props: BranchPickerProps) {
  const { options, allOption, value, ariaLabel, searchPlaceholder } = props;
  const {
    open,
    toggleOpen,
    rootRef,
    inputRef,
    panelRef,
    searchable,
    query,
    setQuery,
    showAll,
    recentOptions,
    groups,
    navigable,
    activeValue,
    setActiveValue,
    select,
    toggleGroup,
    onKeyDown,
  } = useBranchPicker(props);
  const current = value === allOption.value ? allOption : options.find((o) => o.value === value);
  const row = (option: PickerOption, key = option.value) => (
    <PickerRow
      key={key}
      option={option}
      selected={option.value === value}
      active={option.value === activeValue}
      onSelect={select}
      onHover={setActiveValue}
    />
  );

  return (
    <div ref={rootRef} className="relative" onKeyDown={onKeyDown}>
      <button
        type="button"
        aria-haspopup="listbox"
        aria-expanded={open}
        aria-label={ariaLabel}
        onClick={toggleOpen}
        className="flex h-8 w-full cursor-pointer items-center justify-between gap-2 rounded-ctrl border border-line bg-card px-2.5 text-left text-[12px] text-ink shadow-card transition-colors hover:bg-[#FAFAF8] focus-visible:border-ink"
      >
        <span className="truncate font-medium">{current?.label ?? allOption.label}</span>
        <ChevronDown className={cn("size-3.5 shrink-0 text-ink-3 transition-transform duration-150", open && "rotate-180")} />
      </button>

      {open && (
        <div
          ref={panelRef}
          tabIndex={-1}
          className="animate-pop-in absolute left-0 top-full z-50 mt-1.5 w-[min(300px,calc(100vw-24px))] overflow-hidden rounded-ctrl border border-line bg-card shadow-pop outline-none"
        >
          {searchable && (
            <div className="flex items-center gap-2 border-b border-line-subtle px-3">
              <Search className="size-3.5 shrink-0 text-ink-3" aria-hidden />
              <input
                ref={inputRef}
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder={searchPlaceholder}
                aria-label={searchPlaceholder}
                className="h-10 w-full bg-transparent text-[12.5px] text-ink outline-none placeholder:text-ink-4"
              />
            </div>
          )}

          <div role="listbox" aria-label={ariaLabel} className="no-scrollbar max-h-[340px] overflow-y-auto p-1">
            {showAll && row(allOption)}

            {recentOptions.length > 0 && (
              <>
                <p className="label-mono mt-1.5 flex items-center gap-1.5 px-2.5 py-1 text-ink-3">
                  <History className="size-3" aria-hidden /> Terakhir dipilih
                </p>
                {recentOptions.map((o) => row(o, `recent-${o.value}`))}
              </>
            )}

            {groups.map((g) =>
              g.name ? (
                <div key={g.name} className="mt-1.5">
                  <button
                    type="button"
                    onClick={() => toggleGroup(g.name)}
                    aria-expanded={!g.collapsed}
                    className="flex w-full cursor-pointer items-center gap-1.5 rounded-sm2 px-2.5 py-1 text-left hover:bg-hover"
                  >
                    {g.collapsed ? <ChevronRight className="size-3 text-ink-3" /> : <ChevronDown className="size-3 text-ink-3" />}
                    <span className="label-mono min-w-0 flex-1 truncate text-ink-2">{g.name}</span>
                    <span className="font-mono text-[11px] text-ink-3">
                      {g.activeCount}/{g.total}
                    </span>
                  </button>
                  {!g.collapsed && g.options.map((o) => row(o))}
                </div>
              ) : (
                g.options.map((o) => row(o))
              ),
            )}

            {navigable.length === 0 && (
              <p className="px-2.5 py-6 text-center text-[12.5px] text-ink-3">Tidak ada yang cocok dengan “{query}”.</p>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
