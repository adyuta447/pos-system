import Image from "next/image";
import type { CSSProperties } from "react";
import type { Testimonial } from "@/config/landing";

interface TestimonialCardProps {
  testimonial: Testimonial;
  style?: CSSProperties;
}

export function TestimonialCard({ testimonial, style }: TestimonialCardProps) {
  const { logo, quote, name, role, photo } = testimonial;
  return (
    <li
      style={style}
      className="reveal flex w-[min(416px,85vw)] shrink-0 snap-start flex-col gap-12 rounded-[32px] border border-lp-border bg-white p-8 transition-shadow duration-300 hover:shadow-lp-pricing"
    >
      <div className="px-0.5 py-3.5">
        <Image src={logo.src} alt="" width={logo.width} height={30} className="h-[30px] w-auto grayscale" />
      </div>
      <div className="flex flex-col gap-6">
        <p className="text-[18px] leading-[1.5] text-lp-text sm:min-h-[162px]">{quote}</p>
        <div className="flex items-center gap-4">
          <Image src={photo} alt="" width={48} height={48} className="size-12 rounded-full object-cover" />
          <div className="text-[16px] leading-[1.5] text-lp-text">
            <p className="font-semibold">{name}</p>
            <p className="text-lp-supporting">{role}</p>
          </div>
        </div>
      </div>
    </li>
  );
}
