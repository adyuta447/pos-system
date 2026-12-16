import { useEffect, useRef, useState } from "react";

/** Salin ke clipboard dengan umpan balik sementara. */
export function useCopyText(resetMs = 2000) {
  const [state, setState] = useState<"idle" | "copied" | "failed">("idle");

  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  useEffect(() => () => clearTimeout(timer.current), []);

  async function copy(text: string) {
    try {
      await navigator.clipboard.writeText(text);
      setState("copied");
    } catch {
      setState("failed");
    }
    clearTimeout(timer.current);
    timer.current = setTimeout(() => setState("idle"), resetMs);
  }

  return { state, copy };
}
