"use client";

import { useSyncExternalStore } from "react";
import type { UserRole } from "@/config/nav";

export interface ApiUser {
  id: string;
  umkm_id: string | null;
  branch_id: string | null;
  name: string;
  email: string;
  role: UserRole;
  is_active: boolean;
}

// shortcut: token di localStorage rentan XSS, pindah ke cookie httpOnly saat backend mendukung Set-Cookie.
export interface Session {
  accessToken: string;
  user: ApiUser;
}

/** Sesi tersimpan yang tidak berbentuk {accessToken, user} (mis. sesi demo lama) dianggap belum login. */
export function parseSession(raw: string | null): Session | null {
  if (!raw) return null;
  try {
    const s = JSON.parse(raw) as Partial<Session>;
    return typeof s.accessToken === "string" && s.user?.role ? (s as Session) : null;
  } catch {
    return null;
  }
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
    cached = parseSession(raw);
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

export const getToken = (): string | null => read()?.accessToken ?? null;
export const getSession = (): Session | null => read();

/** Pengguna yang login; hanya dipakai di dalam dashboard, yang tampil setelah sesi tervalidasi. */
export function useSessionUser(): ApiUser {
  const session = useSession();
  if (!session) throw new Error("useSessionUser dipakai di luar sesi login");
  return session.user;
}

/** Keluar lalu kembali ke halaman login, atau ke /demo bila sesi demo. */
export function logout(replace: (href: string) => void) {
  const demo = read()?.accessToken === "demo";
  signOut();
  replace(demo ? "/demo" : "/login");
}
