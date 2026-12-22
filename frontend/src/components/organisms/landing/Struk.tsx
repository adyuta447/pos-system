import { HERO_STRUK } from "@/config/landing";

const COLS = 32;
const rp = (n: number) => n.toLocaleString("id-ID");
const row = (left: string, right: string) =>
  left + right.padStart(COLS - left.length);
const center = (text: string) =>
  text.padStart(Math.floor((COLS + text.length) / 2)).padEnd(COLS);
const RULE = "-".repeat(COLS);

function Line({
  children,
  bold,
  rule,
}: {
  children: string;
  bold?: boolean;
  rule?: boolean;
}) {
  return (
    <span
      aria-hidden={rule || undefined}
      className={bold ? "block font-bold" : "block"}
    >
      {children}
    </span>
  );
}

export function Struk() {
  const s = HERO_STRUK;
  const total = s.items.reduce((sum, item) => sum + item.qty * item.price, 0);

  return (
    <div className="lp-paper lp-struk">
      <div className="lp-paper-in px-[1.4em] pb-[2.6em] pt-[2.2em]">
        <div className="whitespace-pre">
          <Line bold>{center(s.store.toUpperCase())}</Line>
          <Line>{center(s.address[0])}</Line>
          <Line>{center(s.address[1])}</Line>
          <Line rule>{RULE}</Line>
          <Line>{`No    : ${s.number}`}</Line>
          <span className="block">
            {`Tgl   : ${s.date} `}
            <span data-clock>09:41:07</span>
          </span>
          <Line>{`Kasir : ${s.cashierName} (${s.cashier})`}</Line>
          <Line rule>{RULE}</Line>
          {s.items.map((item) => (
            <span key={item.name} className="block">
              <Line>{item.name}</Line>
              <Line>
                {row(
                  `  ${item.qty} x ${rp(item.price)}`,
                  rp(item.qty * item.price),
                )}
              </Line>
            </span>
          ))}
          <Line rule>{RULE}</Line>
          <Line>{row("Subtotal", rp(total))}</Line>
          <Line bold>{row("TOTAL", `Rp${rp(total)}`)}</Line>
          <Line>{row(s.method, rp(total))}</Line>
          <Line>{row("Kembali", "0")}</Line>
          <Line rule>{RULE}</Line>
          <span data-stamp className="block font-bold">
            {center("** LUNAS **")}
          </span>
          <Line> </Line>
          <Line>{center("Terima kasih atas kunjungannya")}</Line>
          <Line>{center("Barang yang sudah dibeli tidak")}</Line>
          <Line>{center("dapat ditukar/dikembalikan")}</Line>
        </div>
      </div>
    </div>
  );
}
