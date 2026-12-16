import { Check, ChevronRight, Copy, Plus } from "lucide-react";
import { Button } from "@/components/atoms/Button";
import { DemoLock } from "@/components/atoms/DemoLock";
import { StatusBadge } from "@/components/atoms/StatusBadge";
import { DataTable } from "@/components/molecules/DataTable";
import { Panel } from "@/components/molecules/Panel";
import type { UserRole } from "@/config/nav";
import type { BranchItem } from "@/data/mock";
import { useBranchesView } from "@/hooks/useBranchesView";
import { cn } from "@/lib/cn";

interface BranchesViewProps {
  branches: BranchItem[];
  role: UserRole;
  onToggleLicense: (branchId: string) => void;
  /** Nama UMKM yang tetap tampil walau belum punya cabang. */
  umkmNames?: string[];
  /** Owner saja: membuat UMKM dan cabang baru. */
  onAddUmkm?: () => void;
  onAddBranch?: () => void;
  /** Owner saja: bayar langganan dan lihat riwayat pembayaran per cabang. */
  onPay?: (branch: BranchItem) => void;
  onHistory?: (branch: BranchItem) => void;
}

/** Satu baris per UMKM; klik baris untuk membuka daftar cabangnya. */
export function BranchesView({ branches, umkmNames, role, onToggleLicense, onAddUmkm, onAddBranch, onPay, onHistory }: BranchesViewProps) {
  const canManage = role === "superadmin" || Boolean(onPay || onHistory);
  const { groups, isOpen, toggle, copied, copyKey } = useBranchesView(branches, umkmNames);
  const columns = [
    { label: "UMKM / CABANG" },
    { label: "ADMIN" },
    { label: "KUNCI LISENSI" },
    { label: "MASA AKTIF" },
    { label: "STATUS" },
    canManage && { label: "AKSI", align: "right" as const },
  ];
  const colSpan = canManage ? 6 : 5;

  return (
    <Panel
      title={role === "superadmin" ? "DAFTAR UMKM" : "MANAJEMEN CABANG DAN LISENSI LANGGANAN"}
      bodyClassName="overflow-hidden"
      actions={
        <>
          {onAddUmkm && (
            <Button size="sm" variant="outline" onClick={onAddUmkm}>
              <Plus className="size-3.5" /> Tambah UMKM <DemoLock />
            </Button>
          )}
          {onAddBranch && (
            <Button size="sm" onClick={onAddBranch}>
              <Plus className="size-3.5" /> Tambah Cabang <DemoLock />
            </Button>
          )}
        </>
      }
    >
      <DataTable columns={columns} minWidth="min-w-[840px]">
        {groups.length === 0 && (
          <tr>
            <td colSpan={colSpan} className="px-4 py-10 text-center text-ink-2">
              Belum ada UMKM terdaftar.
            </td>
          </tr>
        )}
        {groups.map((g) => {
          const open = isOpen(g.umkmName);
          const panelId = `cabang-${g.umkmName.replace(/\W+/g, "-")}`;
          return [
            <tr key={g.umkmName} className="h-[48px] border-b border-line-subtle hover:bg-hover">
              <td colSpan={colSpan} className="p-0">
                <button
                  type="button"
                  onClick={() => toggle(g.umkmName)}
                  aria-expanded={open}
                  aria-controls={panelId}
                  className="flex h-[48px] w-full cursor-pointer items-center gap-2 px-4 text-left focus-visible:outline-2 focus-visible:-outline-offset-2 focus-visible:outline-ink"
                >
                  <ChevronRight
                    aria-hidden="true"
                    className={cn("size-4 shrink-0 text-ink-3 transition-transform motion-reduce:transition-none", open && "rotate-90")}
                  />
                  <span className="font-medium text-ink">{g.umkmName}</span>
                  <span className="text-ink-2">
                    · {g.branches.length} cabang, {g.activeCount} aktif
                  </span>
                </button>
              </td>
            </tr>,
            ...(open && g.branches.length === 0
              ? [
                  <tr key={`${g.umkmName}-kosong`} id={panelId} className="border-b border-line-subtle bg-sidebar">
                    <td colSpan={colSpan} className="py-3 pr-4 pl-10 text-[12px] text-ink-2">
                      Belum ada cabang di UMKM ini.
                    </td>
                  </tr>,
                ]
              : []),
            ...(open
              ? g.branches.map((b, i) => (
                  <tr
                    key={b.id}
                    id={i === 0 ? panelId : undefined}
                    className="h-[48px] border-b border-line-subtle bg-sidebar"
                  >
                    <td className="py-2 pr-4 pl-10">
                      <span className="block text-ink">{b.name}</span>
                      <span className="block text-[12px] text-ink-2">{b.city}</span>
                    </td>
                    <td className="px-4 text-ink-2">{b.adminName}</td>
                    <td className="px-4">
                      <span className="flex items-center gap-2">
                        <span className="font-mono text-[12px] text-ink-2">{b.licenseKey}</span>
                        <button
                          type="button"
                          onClick={() => copyKey(b)}
                          aria-label={`Salin kunci lisensi ${b.name}`}
                          className="grid size-7 cursor-pointer place-items-center rounded-sm2 text-ink-3 hover:bg-hover hover:text-ink focus-visible:outline-2 focus-visible:outline-ink"
                        >
                          {copied?.id === b.id && copied.ok ? (
                            <Check aria-hidden="true" className="size-3.5 text-success" />
                          ) : (
                            <Copy aria-hidden="true" className="size-3.5" />
                          )}
                        </button>
                        <span role="status" className="text-[12px] text-ink-2">
                          {copied?.id === b.id ? (copied.ok ? "Tersalin" : "Gagal menyalin") : ""}
                        </span>
                      </span>
                    </td>
                    <td className="px-4 text-ink-2">{b.validUntil}</td>
                    <td className="px-4">
                      <StatusBadge status={b.status} />
                    </td>
                    {canManage && (
                      <td className="px-4 text-right">
                        <span className="flex justify-end gap-2">
                          {role === "superadmin" && b.status === "Aktif" && (
                            <Button size="sm" variant="outline" onClick={() => onToggleLicense(b.id)}>
                              Nonaktifkan <DemoLock />
                            </Button>
                          )}
                          {onPay && (
                            <Button size="sm" variant="dark" onClick={() => onPay(b)}>
                              Bayar Langganan <DemoLock />
                            </Button>
                          )}
                          {onHistory && (
                            <Button size="sm" variant="outline" onClick={() => onHistory(b)}>
                              Riwayat
                            </Button>
                          )}
                        </span>
                      </td>
                    )}
                  </tr>
                ))
              : []),
          ];
        })}
      </DataTable>
    </Panel>
  );
}
