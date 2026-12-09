import type { LucideIcon } from "lucide-react";
import { cn } from "@/lib/cn";

interface FlipToggleProps {
  label: string;
  icon: LucideIcon;
  pressed: boolean;
  dark?: boolean;
  onClick: () => void;
}

export default function FlipToggle({ label, icon: Icon, pressed, dark = false, onClick }: FlipToggleProps) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-pressed={pressed}
      className={cn(
        "flex cursor-pointer items-center gap-2 self-start text-[15px] font-medium underline-offset-4 hover:underline",
        dark ? "text-white/85" : "text-lp-primary",
      )}
    >
      <Icon className="size-4" strokeWidth={2} aria-hidden />
      {label}
    </button>
  );
}
