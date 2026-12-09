import { RotateCw } from "lucide-react";
import CardFrame from "@/components/atoms/CardFrame";
import FlipToggle from "@/components/atoms/FlipToggle";
import { PillLink } from "@/components/atoms/PillLink";
import type { Plan } from "@/config/landing";
import type { BillingPeriod } from "@/hooks/usePricingBilling";
import { cn } from "@/lib/cn";
import { formatRupiahShort } from "@/lib/currency";

interface PricingCardFrontProps {
  plan: Plan;
  price: number;
  period: BillingPeriod;
  dark: boolean;
  flipped: boolean;
  onFlip: () => void;
}

export default function PricingCardFront({ plan, price, period, dark, flipped, onFlip }: PricingCardFrontProps) {
  return (
    <CardFrame dark={dark}>
      <h3 className="text-[32px] font-semibold tracking-[-0.01em]">{plan.name}</h3>

      <div className="flex flex-col gap-3">
        <p className="flex flex-wrap items-center gap-1 font-medium">
          <span key={price} className="animate-pop-in font-mono text-[40px] font-bold tracking-[-0.02em] sm:text-[52px]">
            {formatRupiahShort(price)}
          </span>
          <span className={cn("text-[24px] tracking-[-0.01em]", !dark && "text-lp-supporting")}>
            /{period === "monthly" ? "bulan" : "tahun"}
          </span>
        </p>
        <p className="text-[16px] leading-[1.5] tracking-[-0.01em]">{plan.tagline}</p>
      </div>

      <div className="flex flex-1 flex-col justify-center gap-2">
        <p className={cn("text-[16px] leading-[1.5]", dark ? "text-white/80" : "text-lp-supporting")}>
          {plan.points.length} fitur termasuk dalam paket ini.
        </p>
        <FlipToggle label="Lihat yang Anda dapatkan" icon={RotateCw} pressed={flipped} dark={dark} onClick={onFlip} />
      </div>

      <PillLink href="/login" variant={dark ? "white" : "primary"} className="w-full">
        {plan.cta}
      </PillLink>
    </CardFrame>
  );
}
