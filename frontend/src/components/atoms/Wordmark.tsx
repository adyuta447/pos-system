import { cn } from "@/lib/cn";

interface WordmarkProps {
  className?: string;
  /** Teks putih untuk latar gelap. */
  onDark?: boolean;
}

/** Logo teks Bayarin. */
export function Wordmark({ className, onDark }: WordmarkProps) {
  return (
    <span
      className={cn(
        "inline-flex items-center gap-2.5 whitespace-nowrap",
        className,
      )}
    >
      <span className={cn("text-[20px] font-semibold tracking-[-0.01em] sm:text-[22px]", onDark ? "text-white" : "text-ink")}>
        Bayarin
      </span>
    </span>
  );
}
