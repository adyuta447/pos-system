import Image from "next/image";
import type { CSSProperties } from "react";
import type { Feature } from "@/config/landing";
import { cn } from "@/lib/cn";

interface FeatureCardProps {
  feature: Feature;
  style?: CSSProperties;
}

export default function FeatureCard({ feature, style }: FeatureCardProps) {
  return (
    <li
      style={style}
      data-feature-card
      className={cn(
        "group flex flex-col overflow-hidden rounded-[32px] sticky top-[calc(80px+var(--i,0)*12px)] lg:top-[calc(120px+var(--i,0)*20px)] lg:h-[460px] lg:flex-row",
        feature.background,
      )}
    >
      <div className="flex flex-1 flex-col justify-center gap-6 p-8 text-white md:p-12">
        <span className="self-start rounded-full bg-white/15 px-4 py-1.5 text-[14px] font-medium leading-[1.5]">
          {feature.tag}
        </span>
        <h3 className="text-[32px] font-semibold tracking-[-0.01em] lg:text-[40px]">{feature.title}</h3>
        <p className="text-[16px] leading-[1.5] tracking-[-0.01em] text-white/80">{feature.body}</p>
      </div>
      <div className="flex-1 px-6 md:px-12 lg:pl-0 lg:pr-8 lg:pt-12">
        <div className="relative h-[260px] overflow-hidden rounded-t-[20px] shadow-[0_8px_32px_rgba(0,0,0,0.25)] sm:h-[380px] lg:h-full">
          <Image
            unoptimized
            src={feature.image}
            alt=""
            fill
            sizes="(min-width: 1024px) 656px, 100vw"
            data-feature-shot
            className="object-cover object-left-top transition-transform duration-700 group-hover:scale-[1.03]"
          />
        </div>
      </div>
    </li>
  );
}
