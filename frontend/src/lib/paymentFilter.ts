import { isDateInFilter } from "./date.ts";
import type { Payment } from "./api/mappers";

export const PAYMENT_STATUS_OPTIONS = ["Semua", "Menunggu", "Dikonfirmasi", "Ditolak"] as const;
export const ALL_DATES = "Semua Tanggal";

export type PaymentFilter = { status: string; date: string };

/** `date` memakai format DatePicker: "Semua Tanggal", satu tanggal, atau rentang; diuji terhadap tanggal pengajuan. */
export function filterPayments(payments: Payment[], { status, date }: PaymentFilter): Payment[] {
  return payments.filter((p) => (status === "Semua" || p.status === status) && isDateInFilter(p.submittedAt, date));
}
