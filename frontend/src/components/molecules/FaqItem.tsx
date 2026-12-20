"use client";

import Image from "next/image";
import { useId } from "react";
import type { Faq } from "@/config/landing";
import { cn } from "@/lib/cn";

interface FaqItemProps {
  faq: Faq;
  isOpen: boolean;
  onToggle: () => void;
  isFirst?: boolean;
}

/** Item accordion FAQ dengan transisi tinggi CSS Grid yang halus saat buka dan tutup. */
export function FaqItem({ faq, isOpen, onToggle, isFirst }: FaqItemProps) {
  const buttonId = useId();
  const panelId = useId();

  return (
    <div className={cn("border-lp-border", !isFirst && "border-t")}>
      <button
        id={buttonId}
        type="button"
        aria-expanded={isOpen}
        aria-controls={panelId}
        onClick={onToggle}
        className="flex w-full cursor-pointer items-center gap-6 py-5 text-left"
      >
        <span className="flex-1 text-[18px] font-medium leading-[1.5] text-lp-text md:text-[20px]">
          {faq.question}
        </span>
        <Image
          src="/landing/icon-plus.svg"
          alt=""
          width={24}
          height={24}
          className={cn("shrink-0 transition-transform duration-300 ease-out", isOpen && "rotate-45")}
        />
      </button>
      <div
        id={panelId}
        role="region"
        aria-labelledby={buttonId}
        aria-hidden={!isOpen}
        className={cn(
          "grid transition-[grid-template-rows,opacity] duration-300 ease-out",
          isOpen ? "grid-rows-[1fr] opacity-100" : "grid-rows-[0fr] opacity-0",
        )}
      >
        <div className="overflow-hidden">
          <p className="pb-6 text-[16px] leading-[1.5] tracking-[-0.01em] text-lp-supporting">
            {faq.answer}
          </p>
        </div>
      </div>
    </div>
  );
}
