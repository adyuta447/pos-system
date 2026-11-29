import Image from "next/image";
import type { CSSProperties } from "react";
import { LandingTag } from "@/components/atoms/LandingTag";
import type { Feature } from "@/config/landing";
import { cn } from "@/lib/cn";

interface FeatureCardProps {
  feature: Feature;
  style?: CSSProperties;
}

export function FeatureCard({ feature, style }: FeatureCardProps) {
  return (
    <li
      style={style}
      className={cn("reveal group flex flex-col overflow-hidden rounded-[32px] lg:h-[460px] lg:flex-row", feature.background)}
    >
      <div className="flex flex-1 flex-col justify-center gap-6 p-8 text-white md:p-12">
        <div>
          <LandingTag onDark>{feature.tag}</LandingTag>
        </div>
        <h3 className="text-[32px] font-medium tracking-[-0.01em] lg:text-[40px]">{feature.title}</h3>
        <p className="text-[16px] leading-[1.5] tracking-[-0.01em] text-white/80">{feature.body}</p>
      </div>
      <div className="relative h-[300px] flex-1 overflow-hidden sm:h-[460px]">
        <Image
          unoptimized
          src={feature.image}
          alt=""
          fill
          sizes="(min-width: 1024px) 656px, 100vw"
          className="object-cover object-left-top transition-transform duration-700 group-hover:scale-[1.03]"
        />
      </div>
    </li>
  );
}
