import { ArrowLeft } from "lucide-react";
import CardFrame from "@/components/atoms/CardFrame";
import { CheckItem } from "@/components/atoms/CheckItem";
import FlipToggle from "@/components/atoms/FlipToggle";
import { PillLink } from "@/components/atoms/PillLink";
import type { Plan } from "@/config/landing";

interface PricingCardBackProps {
  plan: Plan;
  dark: boolean;
  flipped: boolean;
  onFlip: () => void;
}

export default function PricingCardBack({ plan, dark, flipped, onFlip }: PricingCardBackProps) {
  return (
    <CardFrame dark={dark} patterned>
      <FlipToggle label="Kembali ke harga" icon={ArrowLeft} pressed={flipped} dark={dark} onClick={onFlip} />

      <div className="flex flex-1 flex-col gap-4">
        <p className="text-[20px] font-semibold leading-[1.3] tracking-[-0.01em]">Yang Anda Dapatkan di {plan.name}</p>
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
    </CardFrame>
  );
}
