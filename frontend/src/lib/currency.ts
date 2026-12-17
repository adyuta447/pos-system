/** Rp30.000 -> "Rp30rb", Rp1.440.000 -> "Rp1,44jt", supaya angka muat di kartu harga di layar kecil. */
export function formatRupiahShort(amount: number): string {
  const format = (value: number) => value.toLocaleString("id-ID", { maximumFractionDigits: 2 });
  if (amount >= 1_000_000) return `Rp${format(amount / 1_000_000)}jt`;
  if (amount >= 1000) return `Rp${format(amount / 1000)}rb`;
  return `Rp${amount}`;
}

export function formatRupiah(amount: number): string {
  const abs = Math.abs(Math.round(amount));
  const formatted = abs.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ".");
  return amount < 0 ? `-Rp${formatted}` : `Rp${formatted}`;
}

/** Angka yang belum punya sumber data dari API ditampilkan "—". */
export function formatRupiahOrDash(amount: number | null): string {
  return amount === null ? "—" : formatRupiah(amount);
}
