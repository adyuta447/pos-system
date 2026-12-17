import { StatusBadge } from "@/components/atoms/StatusBadge";
import { DataTable } from "@/components/molecules/DataTable";
import type { BranchItem } from "@/data/mock";
import type { LicenseDto } from "@/lib/api/mappers";
import { licenseStatusLabel, shortKey } from "@/lib/license";

const COLUMNS = [{ label: "CABANG" }, { label: "KUNCI LISENSI" }, { label: "MASA AKTIF" }, { label: "STATUS" }];

interface UmkmBranchesTableProps {
  branches: BranchItem[];
  licenses: LicenseDto[];
  onOpenLicense: (branch: BranchItem) => void;
}

export function UmkmBranchesTable({ branches, licenses, onOpenLicense }: UmkmBranchesTableProps) {
  // "Nonaktif" saja tidak membedakan lisensi kedaluwarsa dan dicabut.
  function statusDetail(licenseId?: string) {
    const status = licenses.find((l) => l.id === licenseId)?.status;
    return status === "expired" || status === "revoked" ? licenseStatusLabel(status) : undefined;
  }

  return (
    <DataTable columns={COLUMNS} minWidth="min-w-[640px]">
      {branches.length === 0 && (
        <tr>
          <td colSpan={COLUMNS.length} className="px-4 py-10 text-center text-ink-2">
            Belum ada cabang di UMKM ini.
          </td>
        </tr>
      )}
      {branches.map((b) => (
        <tr key={b.id} className="h-[48px] border-b border-line-subtle hover:bg-hover">
          <td className="px-4 py-2">
            <span className="block text-ink">{b.name}</span>
            <span className="block text-[12px] text-ink-2">{b.city}</span>
          </td>
          <td className="px-4">
            {b.licenseKey ? (
              <button
                type="button"
                onClick={() => onOpenLicense(b)}
                aria-label={`Lihat detail lisensi ${b.name}`}
                className="cursor-pointer rounded-sm2 py-1 font-mono text-[12px] text-ink underline decoration-line underline-offset-4 hover:decoration-ink focus-visible:outline-2 focus-visible:outline-ink"
              >
                {shortKey(b.licenseKey)}
              </button>
            ) : (
              <span className="text-ink-3">—</span>
            )}
          </td>
          <td className="px-4 text-ink-2">{b.validUntil || "—"}</td>
          <td className="px-4">
            <StatusBadge status={b.status} label={statusDetail(b.licenseId)} />
          </td>
        </tr>
      ))}
    </DataTable>
  );
}
