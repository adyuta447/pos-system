import { Button } from "@/components/atoms/Button";
import { DemoLock } from "@/components/atoms/DemoLock";
import { DataTable } from "@/components/molecules/DataTable";
import { formatRupiah } from "@/lib/currency";
import type { Payment } from "@/lib/api/mappers";

const COLUMNS = [
  { label: "TANGGAL" },
  { label: "CABANG" },
  { label: "NOMINAL", align: "right" as const },
  { label: "METODE" },
  { label: "STATUS" },
  { label: "AKSI", align: "right" as const },
];

interface UmkmPaymentsTableProps {
  payments: Payment[];
  emptyText: string;
  onViewProof: (payment: Payment) => void;
  onConfirm: (payment: Payment) => void;
}

export function UmkmPaymentsTable({ payments, emptyText, onViewProof, onConfirm }: UmkmPaymentsTableProps) {
  return (
    <DataTable columns={COLUMNS} minWidth="min-w-[760px]">
      {payments.length === 0 && (
        <tr>
          <td colSpan={COLUMNS.length} className="px-4 py-10 text-center text-ink-2">
            {emptyText}
          </td>
        </tr>
      )}
      {payments.map((p) => (
        <tr key={p.id} className="h-[48px] border-b border-line-subtle hover:bg-hover">
          <td className="px-4 text-ink-2">{p.submittedAt}</td>
          <td className="px-4 text-ink">{p.branchName}</td>
          <td className="px-4 text-right font-mono text-ink">{formatRupiah(p.amount)}</td>
          <td className="px-4 text-ink-2">{p.method}</td>
          <td className="px-4 text-ink-2">{p.status}</td>
          <td className="px-4">
            <div className="flex justify-end gap-2">
              {p.hasProof && (
                <Button size="sm" variant="outline" onClick={() => onViewProof(p)}>
                  Lihat Bukti
                </Button>
              )}
              {p.status === "Menunggu" && (
                <Button size="sm" variant="dark" onClick={() => onConfirm(p)}>
                  Konfirmasi <DemoLock />
                </Button>
              )}
            </div>
          </td>
        </tr>
      ))}
    </DataTable>
  );
}
