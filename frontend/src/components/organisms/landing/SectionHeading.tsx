import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

export function Tagline({ children }: { children: ReactNode }) {
  return (
    <span className="label-mono inline-flex items-center gap-2 rounded-full border border-line bg-card px-3 py-1.5 text-ink-2 shadow-card">
      <span className="size-1.5 rounded-full bg-ink" aria-hidden />
      {children}
    </span>
  );
}

interface SectionHeadingProps {
  tagline: string;
  title: ReactNode;
  children?: ReactNode;
  as?: "h1" | "h2";
  className?: string;
}

/** Skala judul dari style guide Figma: H1 48→86px, H2 36→64px, line height 1.1–1.2, tracking -2%. */
export function SectionHeading({ tagline, title, children, as: Tag = "h2", className }: SectionHeadingProps) {
  return (
    <div className={cn("mx-auto flex max-w-[950px] flex-col items-center gap-5 text-center", className)}>
      <Tagline>{tagline}</Tagline>
      <Tag
        className={cn(
          "font-medium tracking-[-0.02em] text-ink text-balance",
          Tag === "h1"
            ? "text-[44px] leading-[1.1] sm:text-[64px] lg:text-[86px] lg:leading-[1.08]"
            : "text-[34px] leading-[1.15] sm:text-[48px] lg:text-[60px] lg:leading-[1.1]",
        )}
      >
        {title}
      </Tag>
      {children && <p className="max-w-[640px] text-[16px] leading-[1.5] text-ink-2 sm:text-[18px]">{children}</p>}
    </div>
  );
}
