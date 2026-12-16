/** Potongan satu halaman untuk tabel; `page` dijepit ke rentang yang ada (mis. setelah data berkurang). */
export function paginate<T>(rows: T[], page: number, size = 10): { items: T[]; page: number; totalPages: number } {
  const totalPages = Math.max(1, Math.ceil(rows.length / size));
  const current = Math.min(Math.max(1, page), totalPages);
  return { items: rows.slice((current - 1) * size, current * size), page: current, totalPages };
}

export const PAGE_SIZES = [10, 25, 50] as const;

/** Nomor halaman yang ditampilkan: paling banyak 7 slot, sisanya "…". Jumlah slot tetap agar tombol tidak bergeser. */
export function pageList(page: number, totalPages: number): (number | "…")[] {
  const range = (from: number, to: number) => Array.from({ length: to - from + 1 }, (_, i) => from + i);
  if (totalPages <= 7) return range(1, totalPages);
  if (page <= 4) return [...range(1, 5), "…", totalPages];
  if (page >= totalPages - 3) return [1, "…", ...range(totalPages - 4, totalPages)];
  return [1, "…", page - 1, page, page + 1, "…", totalPages];
}
