import type { ButtonHTMLAttributes } from "react";
import { cn } from "@/lib/cn";

interface ButtonProps {
  variant?: "outline" | "dark" | "ghost";
  size?: "sm" | "md" | "lg";
}

/** Dipakai juga oleh <Link> yang tampil sebagai tombol. */
export function buttonClass({ variant = "outline", size = "md" }: ButtonProps = {}, className?: string) {
  return cn(
    "inline-flex cursor-pointer items-center justify-center gap-2 rounded-ctrl px-3.5 text-[13px] font-medium transition-all duration-150 active:scale-[0.98] disabled:cursor-not-allowed disabled:opacity-50",
    size === "md" && "h-9",
    size === "sm" && "h-8",
    size === "lg" && "h-11 px-5 text-[14px]",
    variant === "outline" &&
      "border border-line bg-card text-ink shadow-card hover:bg-[#FAFAF8] active:bg-muted",
    variant === "ghost" && "text-ink-2 hover:bg-hover",
    variant === "dark" &&
      "border border-[#111110] bg-gradient-to-b from-[var(--btn-dark-top)] to-[var(--btn-dark-bottom)] text-white shadow-[inset_0_1px_0_rgba(255,255,255,0.18)] hover:brightness-110 active:translate-y-px",
    className,
  );
}

export function Button({ variant, size, className, ...props }: ButtonProps & ButtonHTMLAttributes<HTMLButtonElement>) {
  return <button {...props} className={buttonClass({ variant, size }, className)} />;
}
