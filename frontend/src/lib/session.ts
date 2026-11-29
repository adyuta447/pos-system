"use client";

import { useSyncExternalStore } from "react";
import type { UserRole } from "@/config/nav";

export interface Session {
  email: string;
  role: UserRole;
}

const KEY = "pos.session";
const listeners = new Set<() => void>();
let cachedRaw: string | null = null;
let cached: Session | null = null;
// Cadangan bila localStorage diblokir: sesi hanya hidup sampai tab ditutup.
let memoryRaw: string | null = null;

function read(): Session | null {
  let raw = memoryRaw;
  try {
    raw = window.localStorage.getItem(KEY);
  } catch {}
  // Snapshot harus stabil antar render, jadi parse ulang hanya bila isinya berubah.
  if (raw !== cachedRaw) {
    cachedRaw = raw;
    try {
      cached = raw ? (JSON.parse(raw) as Session) : null;
    } catch {
      cached = null;
    }
  }
  return cached;
}

function write(session: Session | null) {
  memoryRaw = session ? JSON.stringify(session) : null;
  try {
    if (memoryRaw) window.localStorage.setItem(KEY, memoryRaw);
    else window.localStorage.removeItem(KEY);
  } catch {}
  listeners.forEach((l) => l());
}

function subscribe(listener: () => void) {
  listeners.add(listener);
  window.addEventListener("storage", listener);
  return () => {
    listeners.delete(listener);
    window.removeEventListener("storage", listener);
  };
}

/** `undefined` selama render server dan hidrasi, `null` bila belum login. */
export function useSession(): Session | null | undefined {
  return useSyncExternalStore(subscribe, read, () => undefined);
}

export const signIn = (session: Session) => write(session);
export const signOut = () => write(null);
