"use client";

import { useEffect, useRef, useState } from "react";
import { createPortal } from "react-dom";
import { EllipsisVertical } from "lucide-react";
import { IconButton } from "@/components/atoms/IconButton";

export interface ActionItem {
  label: string;
  onSelect: () => void;
  /** Alasan singkat bila aksi tidak bisa dipakai, tampil sebagai keterangan. */
  disabledReason?: string;
}

const MENU_H = 140;

/**
 * Tombol titik tiga dengan menu pilihan. Menu di-portal ke <body> dengan posisi fixed supaya tidak
 * terpotong wadah tabel yang overflow; membuka ke atas bila ruang di bawah tidak cukup.
 */
export function ActionMenu({ items, ariaLabel = "Aksi" }: { items: ActionItem[]; ariaLabel?: string }) {
  const [pos, setPos] = useState<{ top: number; right: number } | null>(null);
  const triggerRef = useRef<HTMLButtonElement>(null);
  const menuRef = useRef<HTMLDivElement>(null);

  function open() {
    const r = triggerRef.current!.getBoundingClientRect();
    const up = r.bottom + MENU_H > window.innerHeight;
    setPos({ top: up ? r.top - MENU_H - 6 : r.bottom + 6, right: window.innerWidth - r.right });
  }

  useEffect(() => {
    if (!pos) return;
    menuRef.current?.querySelector<HTMLElement>("button:not([disabled])")?.focus();
    const close = () => setPos(null);
    function onDown(e: MouseEvent) {
      const t = e.target as Node;
      if (!menuRef.current?.contains(t) && !triggerRef.current?.contains(t)) close();
    }
    function onKey(e: KeyboardEvent) {
      if (e.key !== "Escape") return;
      close();
      triggerRef.current?.focus();
    }
    document.addEventListener("mousedown", onDown);
    document.addEventListener("keydown", onKey);
    window.addEventListener("scroll", close, true);
    window.addEventListener("resize", close);
    return () => {
      document.removeEventListener("mousedown", onDown);
      document.removeEventListener("keydown", onKey);
      window.removeEventListener("scroll", close, true);
      window.removeEventListener("resize", close);
    };
  }, [pos]);

  return (
    <>
      <IconButton
        ref={triggerRef}
        className="ml-auto"
        aria-haspopup="menu"
        aria-expanded={pos !== null}
        aria-label={ariaLabel}
        onClick={() => (pos ? setPos(null) : open())}
      >
        <EllipsisVertical className="size-4" strokeWidth={1.5} />
      </IconButton>
      {pos &&
        createPortal(
          <div
            ref={menuRef}
            role="menu"
            style={{ top: pos.top, right: pos.right }}
            className="animate-pop-in fixed z-50 min-w-[180px] rounded-ctrl border border-line bg-card p-1 shadow-pop"
          >
            {items.map((item) => (
              <button
                key={item.label}
                type="button"
                role="menuitem"
                disabled={Boolean(item.disabledReason)}
                onClick={() => {
                  setPos(null);
                  item.onSelect();
                }}
                className="flex w-full cursor-pointer flex-col items-start rounded-sm2 px-2.5 py-1.5 text-left text-[12.5px] text-ink hover:bg-hover disabled:cursor-not-allowed disabled:text-ink-4 disabled:hover:bg-transparent"
              >
                {item.label}
                {item.disabledReason && <span className="text-[11px] text-ink-4">{item.disabledReason}</span>}
              </button>
            ))}
          </div>,
          document.body,
        )}
    </>
  );
}
