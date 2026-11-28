import { Banknote, ChartColumn, HandCoins, LayoutDashboard, Package, Wallet } from "lucide-react";
import { StatusBadge } from "@/components/atoms/StatusBadge";
import { KpiCard } from "@/components/molecules/KpiCard";
import { cn } from "@/lib/cn";

const NAV = [
  { icon: LayoutDashboard, label: "Ringkasan" },
  { icon: Banknote, label: "Transaksi" },
  { icon: HandCoins, label: "Pemasukan" },
  { icon: Wallet, label: "Pengeluaran" },
  { icon: ChartColumn, label: "Laporan" },
  { icon: Package, label: "Produk & Stok" },
];

const TXNS = [
  { id: "TRX-0412", branch: "Kemang", method: "QRIS", total: "Rp 86.000", status: "Selesai" },
  { id: "TRX-0411", branch: "Depok", method: "Cash", total: "Rp 42.500", status: "Selesai" },
  { id: "TRX-0410", branch: "Kemang", method: "QRIS", total: "Rp 125.000", status: "Tertunda" },
] as const;

const BARS = [0.42, 0.58, 0.35, 0.7, 0.52, 0.8, 0.46, 0.62, 0.9, 0.55, 0.66, 0.74, 0.5, 0.84];

/** Cuplikan statis dashboard, memakai komponen dashboard asli supaya tampilannya selalu sama. */
export function HeroPreview() {
  return (
    <div aria-hidden className="pointer-events-none select-none">
      <div className="overflow-hidden rounded-window border border-white bg-app shadow-window">
        <div className="flex">
          <aside className="hidden w-[200px] shrink-0 flex-col gap-1 border-r border-line bg-sidebar p-3 md:flex">
            <div className="mb-2 flex items-center gap-2 rounded-ctrl bg-switcher p-2">
              <span className="grid size-7 place-items-center rounded-sm2 bg-ink text-[12px] font-bold text-white">P</span>
              <span className="truncate text-[12px] font-semibold text-ink">Kopi Laris Nusantara</span>
            </div>
            {NAV.map(({ icon: Icon, label }, i) => (
              <span
                key={label}
                className={cn(
                  "flex items-center gap-2 rounded-sm2 px-2 py-1.5 text-[12px]",
                  i === 0 ? "bg-card font-medium text-ink shadow-card" : "text-ink-3",
                )}
              >
                <Icon className="size-3.5" strokeWidth={1.75} />
                {label}
              </span>
            ))}
          </aside>

          <div className="min-w-0 flex-1 p-4 sm:p-5">
            <p className="text-[15px] font-semibold text-ink">Selamat datang, Yuta</p>
            <p className="text-[12px] text-ink-3">Menampilkan data seluruh cabang (Harian)</p>

            <div className="mt-4 grid grid-cols-1 gap-3 sm:grid-cols-3">
              <KpiCard label="Pendapatan" value="Rp 4,2 jt" delta="+12%" bars={BARS.slice(0, 12)} hi={[8]} />
              <KpiCard label="Transaksi" value="186" unit="struk" delta="+8%" bars={BARS.slice(2)} hi={[6]} />
              <div className="hidden sm:block">
                <KpiCard label="Produk terjual" value="412" unit="item" delta="+6%" bars={BARS.slice(1, 13)} hi={[4]} />
              </div>
            </div>

            <div className="tray mt-3 hidden sm:block">
              <div className="inner-card overflow-hidden">
                <div className="label-mono grid grid-cols-[1.2fr_1fr_0.8fr_1fr_1fr] gap-3 border-b border-line-subtle px-4 py-2.5 text-ink-2">
                  <span>No. struk</span>
                  <span>Cabang</span>
                  <span>Metode</span>
                  <span>Total</span>
                  <span>Status</span>
                </div>
                {TXNS.map((t) => (
                  <div
                    key={t.id}
                    className="grid grid-cols-[1.2fr_1fr_0.8fr_1fr_1fr] items-center gap-3 border-b border-line-subtle px-4 py-2.5 text-[12.5px] last:border-0"
                  >
                    <span className="font-mono text-ink-4">{t.id}</span>
                    <span className="text-ink">{t.branch}</span>
                    <span className="text-ink-2">{t.method}</span>
                    <span className="font-mono font-medium text-ink">{t.total}</span>
                    <span>
                      <StatusBadge status={t.status} />
                    </span>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
