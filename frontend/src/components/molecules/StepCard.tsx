import Image from "next/image";
import type { SubscriptionStep } from "@/config/landing";

interface StepCardProps {
  step: SubscriptionStep;
  number: number;
}

export default function StepCard({ step, number }: StepCardProps) {
  return (
    <li className="flex w-[86vw] shrink-0 snap-center flex-col overflow-hidden rounded-[32px] bg-lp-primary-darkest p-3 text-white sm:w-[480px] lg:w-[640px] lg:p-4">
      <div className="relative h-[min(260px,30vh)] shrink-0 lg:h-[min(360px,38vh)]">
        <Image
          data-step-illu
          src={step.illustration}
          alt={step.alt}
          fill
          sizes="(min-width: 1024px) 640px, (min-width: 640px) 480px, 86vw"
          className="object-contain p-8 lg:p-10"
        />
      </div>
      <div className="flex flex-1 flex-col gap-3 px-5 pb-5 pt-6 lg:px-8 lg:pb-8 lg:pt-8">
        <p className="text-[14px] font-semibold text-white/60">Langkah {number}</p>
        <h3 className="text-[26px] font-semibold leading-[1.2] tracking-[-0.02em] lg:text-[36px]">{step.title}</h3>
        <p className="text-[16px] leading-[1.55] text-white/80 lg:text-[18px]">{step.body}</p>
      </div>
    </li>
  );
}
