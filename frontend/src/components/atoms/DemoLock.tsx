"use client";

import { Lock } from "lucide-react";
import { useDemoGuard } from "@/hooks/useDemoGuard";

/** Ikon gembok di tombol yang dikunci saat mode demo; tidak tampil di sesi biasa. */
export function DemoLock() {
  const { isDemo } = useDemoGuard();
  return isDemo ? <Lock className="size-3.5" aria-label="Terkunci di mode demo" /> : null;
}
