import type { LinePoint, SalesRange } from "../../types/sales";
import { WEEKDAYS_ID } from "../date.ts";
import type { ApiRange } from "./period.ts";
import type { SummaryDto } from "./mappers.ts";

const MONTHS = ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"];
const iso = (d: Date) =>
  `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;

/** Query ringkasan untuk grafik tren: 7 hari terakhir, 12 bulan setahun, atau per tahun dalam rentang. */
export function trendQuery(range: SalesRange, year: string, yearRange: string, today = new Date()): ApiRange {
  if (range === "Mingguan") {
    const start = new Date(today.getFullYear(), today.getMonth(), today.getDate() - 6);
    return { from: iso(start), to: iso(today), period: "daily" };
  }
  if (range === "Bulanan") return { from: `${year}-01-01`, to: `${year}-12-31`, period: "monthly" };
  const [first, last] = yearRange.split(" - ");
  return { from: `${first}-01-01`, to: `${last}-12-31`, period: "monthly" };
}

/** Deret API (jarang, hanya tanggal yang ada penjualan) menjadi titik grafik lengkap, nilai dalam ribuan rupiah. */
export function toLinePoints(range: SalesRange, series: SummaryDto["series"], q: ApiRange): LinePoint[] {
  const k = (rp: number) => Math.round(rp / 1000);
  if (range === "Mingguan") {
    const [y, m, d] = q.from.split("-").map(Number);
    return Array.from({ length: 7 }, (_, i) => {
      const day = new Date(y, m - 1, d + i);
      const total = series.find((p) => p.date === iso(day))?.revenue ?? 0;
      const name = WEEKDAYS_ID[(day.getDay() + 6) % 7];
      return { label: `${name}, ${day.getDate()} ${MONTHS[day.getMonth()]}`, monthLabel: name, value: k(total) };
    });
  }
  if (range === "Bulanan") {
    const year = q.from.slice(0, 4);
    return MONTHS.map((name, i) => {
      const total = series.find((p) => p.date.startsWith(`${year}-${String(i + 1).padStart(2, "0")}`))?.revenue ?? 0;
      return { label: `${name} ${year}`, monthLabel: name, value: k(total) };
    });
  }
  const first = Number(q.from.slice(0, 4));
  const last = Number(q.to.slice(0, 4));
  return Array.from({ length: last - first + 1 }, (_, i) => {
    const year = String(first + i);
    const total = series.filter((p) => p.date.startsWith(year)).reduce((s, p) => s + p.revenue, 0);
    return { label: year, monthLabel: year, value: k(total) };
  });
}
