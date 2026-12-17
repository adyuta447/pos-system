import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

interface SectionTitleProps {
  title: ReactNode;
  children?: ReactNode;
  className?: string;
}

/** Judul section landing: H2 + teks pendukung (tanpa badge, sesuai arahan desain). */
export function SectionTitle({ title, children, className }: SectionTitleProps) {
  return (
    <div className={cn("mx-auto flex max-w-[950px] flex-col items-center gap-4 text-center", className)}>
      <div className="flex flex-col items-center gap-6">
        <h2 data-split="lines" className="text-balance text-[36px] font-semibold leading-[1.2] tracking-[-0.01em] text-lp-text md:text-[48px] lg:text-[64px] lg:leading-[normal]">
          {title}
        </h2>
        {children && (
          <p className="reveal max-w-[600px] text-[16px] leading-[1.5] tracking-[-0.01em] text-lp-supporting">{children}</p>
        )}
      </div>
    </div>
  );
}
