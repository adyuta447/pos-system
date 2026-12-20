import Link from "next/link";
import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

export type PillVariant = "primary" | "outline" | "white" | "outline-white";

const PILL: Record<PillVariant, string> = {
  primary: "border-lp-primary bg-lp-primary text-white hover:brightness-125",
  outline: "border-lp-primary text-lp-primary hover:bg-lp-primary/5",
  white: "border-white bg-white text-lp-primary hover:bg-white/90",
  "outline-white": "border-white text-white hover:bg-white/10",
};

/** Kelas tombol pill, dipakai juga oleh <button> (mis. submit login). */
export function pillClass(variant: PillVariant = "primary", className?: string) {
  return cn(
    "inline-flex cursor-pointer items-center justify-center gap-2 whitespace-nowrap rounded-full border px-6 py-3 text-[16px] font-medium leading-[1.5] tracking-[-0.01em] transition active:scale-[0.98] disabled:cursor-not-allowed disabled:opacity-50",
    PILL[variant],
    className,
  );
}

interface PillLinkProps {
  href: string;
  variant?: PillVariant;
  className?: string;
  children: ReactNode;
}

export function PillLink({ href, variant = "primary", className, children }: PillLinkProps) {
  return (
    <Link href={href} className={pillClass(variant, className)}>
      {children}
    </Link>
  );
}
