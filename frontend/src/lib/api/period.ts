import type { HeaderPeriod } from "../../components/molecules/DailyDatePill";
import { parseDateFilter } from "../date.ts";

export type ApiRange = { from: string; to: string; period: "daily" | "monthly" };

const iso = (d: Date) =>
  `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;

/** Rentang `from`/`to` (YYYY-MM-DD) untuk API dari periode header dan label tanggal yang dipilih. */
export function periodRange(period: HeaderPeriod, selectedDate: string): ApiRange {
  const picked = parseDateFilter(selectedDate);
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  // "Semua Tanggal": API mewajibkan from/to, jadi pakai batas bawah yang jauh sebelum data pertama.
  if (selectedDate === "Semua Tanggal") return { from: "2000-01-01", to: iso(today), period: "daily" };
  // Label rentang dari pemilih tanggal sudah menentukan batasnya sendiri.
  if (picked && picked.start.getTime() !== picked.end.getTime()) {
    return { from: iso(picked.start), to: iso(picked.end), period: "daily" };
  }
  const d = picked?.start ?? today;
  if (period === "Mingguan") {
    const monday = new Date(d.getFullYear(), d.getMonth(), d.getDate() - ((d.getDay() + 6) % 7));
    const sunday = new Date(monday.getFullYear(), monday.getMonth(), monday.getDate() + 6);
    return { from: iso(monday), to: iso(sunday), period: "daily" };
  }
  if (period === "Bulanan") {
    return {
      from: iso(new Date(d.getFullYear(), d.getMonth(), 1)),
      to: iso(new Date(d.getFullYear(), d.getMonth() + 1, 0)),
      period: "daily",
    };
  }
  return { from: iso(d), to: iso(d), period: "daily" };
}
