import { ChevronDown } from "lucide-react";
import { Button } from "@/components/atoms/Button";
import { PaginationBar } from "@/components/molecules/PaginationBar";
import type { useTransactionsTable } from "@/hooks/useTransactionsTable";

interface TransactionsFooterProps {
  table: ReturnType<typeof useTransactionsTable>;
  fadeBottom: boolean;
}

/** Tombol "Muat lebih banyak" saat pratinjau, atau info halaman + paginasi. */
export function TransactionsFooter({ table, fadeBottom }: TransactionsFooterProps) {
  return (
    <>
      {table.showBlurredPreview && (
        <div className="flex justify-center border-t border-line-subtle bg-card px-4 py-2.5">
          <Button size="sm" variant="outline" onClick={table.expand}>
            <ChevronDown className="size-3.5" />
            Muat lebih banyak ({table.total} transaksi)
          </Button>
        </div>
      )}

      {table.showPagination && (
        <PaginationBar
          page={table.page}
          totalPages={table.totalPages}
          total={table.total}
          pageSize={table.pageSize}
          noun="transaksi"
          onPageChange={table.setPage}
          onPageSizeChange={table.setPageSize}
        >
          {fadeBottom && (
            <button
              type="button"
              onClick={table.collapse}
              className="cursor-pointer text-[12px] font-medium text-ink-2 underline-offset-2 hover:text-ink hover:underline"
            >
              Ringkas
            </button>
          )}
        </PaginationBar>
      )}
    </>
  );
}
