import type { CSSProperties } from "react";
import { CheckItem } from "@/components/atoms/CheckItem";
import { LandingTag } from "@/components/atoms/LandingTag";
import { PillLink } from "@/components/atoms/PillLink";
import type { Plan, PlanVariant } from "@/config/landing";
import type { BillingPeriod } from "@/hooks/usePricingBilling";
import { cn } from "@/lib/cn";
import { formatRupiahShort } from "@/lib/currency";

const CARD: Record<PlanVariant, string> = {
  light: "border-lp-primary bg-lp-primary-light text-lp-text shadow-lp-pricing",
  popular: "border-lp-primary bg-lp-primary-darkest text-white shadow-lp-pricing",
  plain: "border-lp-border bg-white text-lp-text",
};

interface PricingCardProps {
  plan: Plan;
  price: number;
  period: BillingPeriod;
  style?: CSSProperties;
}

export function PricingCard({ plan, price, period, style }: PricingCardProps) {
  const dark = plan.variant === "popular";

  return (
    <article
      style={style}
      className={cn(
        "reveal flex flex-col gap-8 rounded-[32px] border p-8 transition-transform duration-300 hover:-translate-y-1",
        CARD[plan.variant],
      )}
    >
      <div className="flex items-center justify-between gap-3">
        <h3 className="text-[32px] font-medium tracking-[-0.01em]">{plan.name}</h3>
        {dark && (
          <LandingTag icon="/landing/icon-crown.svg" onDark>
            Paling Populer
          </LandingTag>
        )}
      </div>

      <div className="flex flex-col gap-3">
        <p className="flex items-center gap-1 font-medium">
          <span key={price} className="animate-pop-in font-mono text-[40px] font-bold tracking-[-0.02em] sm:text-[52px]">
            {formatRupiahShort(price)}
          </span>
          <span className={cn("text-[24px] tracking-[-0.01em]", !dark && "text-lp-supporting")}>
            /{period === "monthly" ? "bulan" : "tahun"}
          </span>
        </p>
        <p className="text-[16px] leading-[1.5] tracking-[-0.01em]">{plan.tagline}</p>
      </div>

      <hr className={cn("border-t", dark ? "border-white/30" : "border-lp-border")} />

      <div className="flex flex-1 flex-col gap-4 py-2">
        <p className="text-[16px] font-semibold leading-[1.5] tracking-[-0.01em]">Yang Anda Dapatkan</p>
        <ul className="flex flex-col gap-4">
          {plan.points.map((point) => (
            <CheckItem key={point} icon={dark ? "circle-white" : "circle"}>
              {point}
            </CheckItem>
          ))}
        </ul>
      </div>

      <PillLink href="/login" variant={dark ? "white" : "primary"} className="w-full">
        {plan.cta}
      </PillLink>
    </article>
  );
}
