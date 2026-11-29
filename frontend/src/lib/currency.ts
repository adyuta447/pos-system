/** Rp30.000 -> "Rp30rb", Rp1.440.000 -> "Rp1,44jt", supaya angka muat di kartu harga di layar kecil. */
export function formatRupiahShort(amount: number): string {
  const format = (value: number) => value.toLocaleString("id-ID", { maximumFractionDigits: 2 });
  if (amount >= 1_000_000) return `Rp${format(amount / 1_000_000)}jt`;
  if (amount >= 1000) return `Rp${format(amount / 1000)}rb`;
  return `Rp${amount}`;
}
