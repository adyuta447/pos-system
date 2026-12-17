import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

interface CardFrameProps {
  dark?: boolean;
  patterned?: boolean;
  children: ReactNode;
}

const PATTERN = {
  dark: "bg-[repeating-linear-gradient(45deg,rgba(255,255,255,0.05)_0_2px,transparent_2px_12px)]",
  light: "bg-[repeating-linear-gradient(45deg,rgba(24,121,77,0.06)_0_2px,transparent_2px_12px)]",
};

export default function CardFrame({ dark = false, patterned = false, children }: CardFrameProps) {
  return (
    <div
      className={cn(
        "flex h-full flex-col gap-8 rounded-[20px] border p-7",
        dark ? "border-white/20" : "border-lp-primary/25",
        patterned && PATTERN[dark ? "dark" : "light"],
      )}
    >
      {children}
    </div>
  );
}
