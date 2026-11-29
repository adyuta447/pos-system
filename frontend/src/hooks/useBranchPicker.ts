import { useEffect, useMemo, useRef, useState, type KeyboardEvent } from "react";
import type { BranchStatus } from "@/data/mock";
import { useClickOutside } from "./useClickOutside";

export interface PickerOption {
  value: string;
  label: string;
  hint?: string;
  group?: string;
  status?: BranchStatus;
}

export interface PickerGroup {
  name: string;
  options: PickerOption[];
  activeCount: number;
  total: number;
  collapsed: boolean;
}

/** Kolom pencarian baru muncul mulai jumlah pilihan ini; di bawahnya cukup daftar biasa. */
export const SEARCH_THRESHOLD = 8;
const RECENT_LIMIT = 3;

interface UseBranchPickerProps {
  options: PickerOption[];
  allOption: PickerOption;
  onChange: (value: string) => void;
  /** Kunci localStorage untuk daftar "terakhir dipilih". */
  recentKey: string;
}

function readRecent(key: string): string[] {
  try {
    return JSON.parse(localStorage.getItem(key) ?? "[]") as string[];
  } catch {
    return [];
  }
}

const normalize = (text: string) => text.toLowerCase().normalize("NFKD").replace(/\p{Diacritic}/gu, "");

export function useBranchPicker({ options, allOption, onChange, recentKey }: UseBranchPickerProps) {
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState("");
  const [collapsed, setCollapsed] = useState<Set<string>>(new Set());
  const [recent, setRecent] = useState<string[]>(() => readRecent(recentKey));
  const [activeIndex, setActiveIndex] = useState(0);
  const rootRef = useRef<HTMLDivElement>(null);
  const inputRef = useRef<HTMLInputElement>(null);
  const panelRef = useRef<HTMLDivElement>(null);

  useClickOutside({ ref: rootRef, onOutside: () => setOpen(false), enabled: open, closeOnEscape: true });

  const searchable = options.length >= SEARCH_THRESHOLD;
  const q = normalize(query.trim());

  const view = useMemo(() => {
    const matches = q
      ? options.filter((o) => normalize(`${o.label} ${o.hint ?? ""} ${o.group ?? ""}`).includes(q))
      : options;
    const recentOptions =
      searchable && !q
        ? recent.map((v) => options.find((o) => o.value === v)).filter((o): o is PickerOption => !!o).slice(0, RECENT_LIMIT)
        : [];
    const byGroup = new Map<string, PickerOption[]>();
    for (const o of matches) {
      const key = o.group ?? "";
      byGroup.set(key, [...(byGroup.get(key) ?? []), o]);
    }
    const groups: PickerGroup[] = [...byGroup].map(([name, list]) => ({
      name,
      options: list,
      activeCount: options.filter((o) => (o.group ?? "") === name && o.status === "Aktif").length,
      total: options.filter((o) => (o.group ?? "") === name).length,
      // Saat mencari, semua grup dibuka supaya hasil tidak tersembunyi.
      collapsed: !q && !!name && collapsed.has(name),
    }));
    const showAll = !q || normalize(allOption.label).includes(q);
    // Urutan yang bisa dipilih dengan panah atas/bawah.
    const navigable = [
      ...(showAll ? [allOption] : []),
      ...recentOptions,
      ...groups.flatMap((g) => (g.collapsed ? [] : g.options)),
    ];
    return { recentOptions, groups, showAll, navigable };
  }, [q, options, allOption, recent, collapsed, searchable]);

  useEffect(() => {
    // Daftar pendek tidak punya input: fokus ke panel supaya panah atas/bawah tetap jalan.
    if (open) (inputRef.current ?? panelRef.current)?.focus();
  }, [open]);

  function openPicker() {
    setQuery("");
    setActiveIndex(0);
    setOpen(true);
  }

  function select(next: string) {
    onChange(next);
    setOpen(false);
    if (next === allOption.value) return;
    const updated = [next, ...recent.filter((v) => v !== next)].slice(0, RECENT_LIMIT);
    setRecent(updated);
    try {
      localStorage.setItem(recentKey, JSON.stringify(updated));
    } catch {}
  }

  function toggleGroup(name: string) {
    setCollapsed((prev) => {
      const nextSet = new Set(prev);
      if (nextSet.has(name)) nextSet.delete(name);
      else nextSet.add(name);
      return nextSet;
    });
  }

  function onKeyDown(e: KeyboardEvent) {
    const count = view.navigable.length;
    if (e.key === "ArrowDown" || e.key === "ArrowUp") {
      e.preventDefault();
      if (!count) return;
      setActiveIndex((i) => (i + (e.key === "ArrowDown" ? 1 : -1) + count) % count);
    } else if (e.key === "Enter") {
      e.preventDefault();
      const target = view.navigable[activeIndex];
      if (target) select(target.value);
    }
  }

  return {
    open,
    openPicker,
    close: () => setOpen(false),
    toggleOpen: () => (open ? setOpen(false) : openPicker()),
    rootRef,
    inputRef,
    panelRef,
    searchable,
    query,
    setQuery: (next: string) => {
      setQuery(next);
      setActiveIndex(0);
    },
    ...view,
    activeValue: view.navigable[activeIndex]?.value,
    setActiveValue: (v: string) => setActiveIndex(Math.max(0, view.navigable.findIndex((o) => o.value === v))),
    select,
    toggleGroup,
    onKeyDown,
  };
}
