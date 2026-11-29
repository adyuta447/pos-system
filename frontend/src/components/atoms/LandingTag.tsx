import Image from "next/image";
import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

interface LandingTagProps {
  children: ReactNode;
  icon?: string;
  /** Varian transparan untuk latar gelap. */
  onDark?: boolean;
}

/** Label pill bergaya label section dashboard (mono, uppercase). */
export function LandingTag({ children, icon, onDark }: LandingTagProps) {
  return (
    <span
      className={cn(
        "label-mono inline-flex items-center gap-2 whitespace-nowrap rounded-full border px-3 py-1.5",
        onDark ? "border-white/15 bg-white/10 text-white/80" : "border-line bg-card text-ink-2 shadow-card",
      )}
    >
      {icon ? (
        <Image src={icon} alt="" width={14} height={14} className={cn(onDark ? "invert" : "brightness-0")} />
      ) : (
        <span className={cn("size-1.5 rounded-full", onDark ? "bg-white" : "bg-ink")} aria-hidden />
      )}
      {children}
    </span>
  );
}
