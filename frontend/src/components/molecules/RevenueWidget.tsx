import { cn } from "@/lib/cn";

const BARS: [height: number, solid: boolean][] = [
  [30.3, false], [34.7, true], [52, false], [56.3, true], [60.7, false], [65, true], [39, false], [43.3, true],
];

const CHANNELS = [
  ["Tunai", "Rp1,2 jt"],
  ["QRIS", "Rp740rb"],
  ["Pemasukan lain", "Rp160rb"],
];

/** Kartu ilustrasi "Pendapatan Hari Ini" di section solusi. Dekoratif. */
export function RevenueWidget() {
  return (
    <div aria-hidden className="w-[220px] drop-shadow-[0_0_4px_rgba(17,17,16,0.08)]">
      <div className="flex flex-col gap-0.5 rounded-t-[20px] bg-lp-primary px-[19px] pt-3.5 text-white">
        <p className="text-[12px] font-medium leading-[1.5]">Pendapatan Hari Ini</p>
        <p className="font-mono text-[22px] font-bold leading-6">Rp2,1 jt</p>
        <div className="mt-1 flex h-[65px] items-end">
          {BARS.map(([height, solid], i) => (
            <span
              key={i}
              style={{ height }}
              className={cn("w-[7px] rounded-t-[10px]", solid ? "mr-[29.5px] bg-white" : "mr-[3.5px] bg-white/30")}
            />
          ))}
        </div>
      </div>
      <div className="flex flex-col gap-3 rounded-b-[20px] bg-white px-[19px] py-3 text-[12px] leading-[1.5] text-lp-text">
        {CHANNELS.map(([label, amount], i) => (
          <div key={label} className={cn("flex items-center justify-between", i < CHANNELS.length - 1 && "border-b border-lp-border pb-2")}>
            <span className="font-medium">{label}</span>
            <span className="font-mono font-semibold">{amount}</span>
          </div>
        ))}
      </div>
    </div>
  );
}
