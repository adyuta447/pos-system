"use client";

import type { CSSProperties } from "react";
import FlipCard from "@/components/molecules/FlipCard";
import PricingCardBack from "@/components/molecules/PricingCardBack";
import PricingCardFront from "@/components/molecules/PricingCardFront";
import type { Plan, PlanVariant } from "@/config/landing";
import useFlip from "@/hooks/useFlip";
import type { BillingPeriod } from "@/hooks/usePricingBilling";
import { cn } from "@/lib/cn";

interface PricingCardProps {
  plan: Plan;
  price: number;
  period: BillingPeriod;
  style?: CSSProperties;
}

const VARIANT: Record<PlanVariant, string> = {
  light: "border-lp-primary/30 bg-lp-primary-light text-lp-text",
  popular: "border-lp-primary bg-lp-primary-darkest text-white",
  plain: "border-lp-border bg-white text-lp-text",
};

export default function PricingCard({ plan, price, period, style }: PricingCardProps) {
  const { ref, flipped, toggle } = useFlip();
  const dark = plan.variant === "popular";

  return (
    <FlipCard
      innerRef={ref}
      flipped={flipped}
      onToggle={toggle}
      ariaLabel={`Paket ${plan.name}`}
      style={style}
      faceClassName={cn("rounded-[28px] border p-3", VARIANT[plan.variant])}
      className="reveal w-[85vw] max-w-[360px] shrink-0 snap-center transition-transform duration-300 hover:-translate-y-1 lg:w-full lg:max-w-none"
      front={<PricingCardFront plan={plan} price={price} period={period} dark={dark} flipped={flipped} onFlip={toggle} />}
      back={<PricingCardBack plan={plan} dark={dark} flipped={flipped} onFlip={toggle} />}
    />
  );
}
