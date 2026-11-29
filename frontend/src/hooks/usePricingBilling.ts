import { useState } from "react";
import { YEARLY_DISCOUNT, type Plan } from "@/config/landing";

export type BillingPeriod = "monthly" | "yearly";

export function yearlyPrice(monthlyPrice: number): number {
  return Math.round(monthlyPrice * 12 * (1 - YEARLY_DISCOUNT));
}

/** Periode tagihan pada kartu harga dan harga paket untuk periode itu. */
export function usePricingBilling(initial: BillingPeriod = "monthly") {
  const [period, setPeriod] = useState<BillingPeriod>(initial);
  const priceOf = (plan: Plan) => (period === "monthly" ? plan.monthlyPrice : yearlyPrice(plan.monthlyPrice));
  return { period, setPeriod, priceOf };
}
