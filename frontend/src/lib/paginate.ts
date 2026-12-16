/** Potongan satu halaman untuk tabel; `page` dijepit ke rentang yang ada (mis. setelah data berkurang). */
export function paginate<T>(rows: T[], page: number, size = 10): { items: T[]; page: number; totalPages: number } {
  const totalPages = Math.max(1, Math.ceil(rows.length / size));
  const current = Math.min(Math.max(1, page), totalPages);
  return { items: rows.slice((current - 1) * size, current * size), page: current, totalPages };
}
