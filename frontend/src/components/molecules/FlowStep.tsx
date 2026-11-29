import type { CSSProperties } from "react";
import type { SubscriptionStep } from "@/config/landing";

interface FlowStepProps {
  step: SubscriptionStep;
  index: number;
  style?: CSSProperties;
}

/** Satu langkah bernomor pada garis waktu vertikal. */
export function FlowStep({ step, index, style }: FlowStepProps) {
  return (
    <li style={style} className="reveal relative flex gap-5 pb-8 last:pb-0">
      <span
        aria-hidden
        className="absolute left-[19px] top-10 h-[calc(100%-40px)] w-px bg-line [li:last-child>&]:hidden"
      />
      <span className="grid size-10 shrink-0 place-items-center rounded-full border border-line bg-card font-mono text-[13px] font-bold text-ink shadow-card">
        {String(index + 1).padStart(2, "0")}
      </span>
      <div className="pt-1.5">
        <h3 className="text-[18px] font-medium tracking-[-0.01em] text-ink">{step.title}</h3>
        <p className="mt-1 text-[15px] leading-[1.5] text-ink-2">{step.body}</p>
      </div>
    </li>
  );
}
