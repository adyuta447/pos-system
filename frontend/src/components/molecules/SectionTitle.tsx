import type { ReactNode } from "react";
import { LandingTag } from "@/components/atoms/LandingTag";
import { cn } from "@/lib/cn";

interface SectionTitleProps {
  tag: string;
  title: ReactNode;
  children?: ReactNode;
  className?: string;
}

/** Judul section landing: tag + H2 + teks pendukung. */
export function SectionTitle({ tag, title, children, className }: SectionTitleProps) {
  return (
    <div className={cn("reveal mx-auto flex max-w-[950px] flex-col items-center gap-4 text-center", className)}>
      <LandingTag>{tag}</LandingTag>
      <div className="flex flex-col items-center gap-6">
        <h2 className="text-balance text-[36px] font-medium leading-[1.2] tracking-[-0.01em] text-lp-text md:text-[48px] lg:text-[64px] lg:leading-[normal]">
          {title}
        </h2>
        {children && (
          <p className="max-w-[600px] text-[16px] leading-[1.5] tracking-[-0.01em] text-lp-supporting">{children}</p>
        )}
      </div>
    </div>
  );
}
