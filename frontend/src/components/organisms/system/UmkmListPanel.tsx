"use client";

import { useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { ChevronRight } from "lucide-react";
import { DataTable } from "@/components/molecules/DataTable";
import { PaginationBar } from "@/components/molecules/PaginationBar";
import { Panel } from "@/components/molecules/Panel";
import type { UmkmRow } from "@/lib/groupBranches";
import { PAGE_SIZES, paginate } from "@/lib/paginate";

const COLUMNS = [
  { label: "NO" },
  { label: "UMKM" },
  { label: "OWNER" },
  { label: "TELEPON" },
  { label: "JUMLAH CABANG", align: "right" as const },
  { label: "CABANG AKTIF", align: "right" as const },
];

/** Daftar UMKM superadmin; tiap baris membuka halaman detailnya. */
export function UmkmListPanel({ rows }: { rows: UmkmRow[] }) {
  const router = useRouter();
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState<number>(PAGE_SIZES[0]);
  const current = paginate(rows, page, pageSize);
  return (
    <Panel title="DAFTAR UMKM">
      <DataTable columns={COLUMNS} minWidth="min-w-[840px]">
        {rows.length === 0 && (
          <tr>
            <td colSpan={COLUMNS.length} className="px-4 py-10 text-center text-ink-2">
              Belum ada UMKM terdaftar.
            </td>
          </tr>
        )}
        {current.items.map((u, i) => (
          // Klik baris untuk mouse; keyboard dan pembaca layar memakai tautan nama UMKM.
          <tr
            key={u.id}
            onClick={() => router.push(`/branches/${u.id}`)}
            className="h-[48px] cursor-pointer border-b border-line-subtle hover:bg-hover"
          >
            <td className="w-14 px-4 font-mono text-[12px] text-ink-3">{(current.page - 1) * pageSize + i + 1}</td>
            <td className="px-4">
              <Link
                href={`/branches/${u.id}`}
                onClick={(e) => e.stopPropagation()}
                className="inline-flex items-center gap-1 rounded-sm2 font-medium text-ink focus-visible:outline-2 focus-visible:outline-ink"
              >
                {u.name}
                <ChevronRight aria-hidden="true" className="size-3.5 text-ink-3" />
              </Link>
            </td>
            <td className="px-4 py-2">
              <span className="block text-ink">{u.owner?.name ?? "—"}</span>
              {u.owner && <span className="block text-[12px] text-ink-2">{u.owner.email}</span>}
            </td>
            <td className="px-4 font-mono text-[12px] text-ink-2">{u.phone || "—"}</td>
            <td className="px-4 text-right text-ink">{u.branchCount}</td>
            <td className="px-4 text-right text-ink">{u.activeCount}</td>
          </tr>
        ))}
      </DataTable>
      <PaginationBar
        page={current.page}
        totalPages={current.totalPages}
        total={rows.length}
        pageSize={pageSize}
        noun="UMKM"
        onPageChange={setPage}
        onPageSizeChange={(size) => {
          setPageSize(size);
          setPage(1);
        }}
      />
    </Panel>
  );
}
