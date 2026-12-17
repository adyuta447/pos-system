import type { ReactNode } from "react";
import { Pagination } from "@/components/molecules/Pagination";
import { Select } from "@/components/molecules/Select";
import { PAGE_SIZES } from "@/lib/paginate";

interface PaginationBarProps {
  page: number;
  totalPages: number;
  total: number;
  pageSize: number;
  /** Nama data, mis. "transaksi". */
  noun: string;
  onPageChange: (page: number) => void;
  onPageSizeChange: (size: number) => void;
  /** Tambahan di samping info, mis. tombol "Ringkas". */
  children?: ReactNode;
}

const SIZE_OPTIONS = PAGE_SIZES.map((n) => ({ value: String(n), label: `${n} baris` }));

/** Kaki tabel: info rentang, jumlah baris per halaman, dan nomor halaman. Sembunyi bila tidak ada data. */
export function PaginationBar({ page, totalPages, total, pageSize, noun, onPageChange, onPageSizeChange, children }: PaginationBarProps) {
  if (total === 0) return null;
  const strong = "font-mono font-medium text-ink";
  return (
    <div className="flex flex-wrap items-center justify-between gap-3 border-t border-line-subtle px-4 py-2.5 text-[12px] text-ink-3">
      <div className="flex flex-wrap items-center gap-3">
        <span>
          Menampilkan{" "}
          <strong className={strong}>
            {(page - 1) * pageSize + 1}-{Math.min(page * pageSize, total)}
          </strong>{" "}
          dari <strong className={strong}>{total}</strong> {noun}
        </span>
        <Select
          ariaLabel="Jumlah baris per halaman"
          size="sm"
          className="w-[110px]"
          value={String(pageSize)}
          options={SIZE_OPTIONS}
          onChange={(v) => onPageSizeChange(Number(v))}
        />
        {children}
      </div>
      <Pagination page={page} totalPages={totalPages} onPageChange={onPageChange} />
    </div>
  );
}
