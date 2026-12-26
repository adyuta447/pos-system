import { Check, Copy } from "lucide-react";
import { Button } from "@/components/atoms/Button";
import { DemoLock } from "@/components/atoms/DemoLock";
import { InfoList } from "@/components/molecules/InfoList";
import { Modal } from "@/components/molecules/Modal";
import type { BranchItem } from "@/types";
import { formatRupiah } from "@/lib/currency";
import { useCopyText } from "@/hooks/useCopyText";
import type { LicenseDto, Payment } from "@/lib/api/mappers";
import { formatDisplayDate } from "@/lib/date";
import { daysLeft, licenseStatusLabel } from "@/lib/license";

interface LicenseDetailDialogProps {
  license: LicenseDto;
  branch: BranchItem;
  payment: Payment | null;
  /** Hanya untuk lisensi aktif. */
  onRevoke?: () => void;
  onClose: () => void;
}

const date = (value?: string | null) => (value ? formatDisplayDate(new Date(value)) : "—");

export function LicenseDetailDialog({ license, branch, payment, onRevoke, onClose }: LicenseDetailDialogProps) {
  const { state, copy } = useCopyText();
  const left = license.status === "active" ? daysLeft(license.expires_at ?? "") : null;
  return (
    <Modal title="Detail Lisensi" onClose={onClose}>
      <p className="break-all rounded-ctrl bg-muted p-3 font-mono text-[13px] text-ink">{license.license_key}</p>
      <div className="mt-2 flex items-center gap-2">
        <Button size="sm" variant="outline" onClick={() => copy(license.license_key)}>
          {state === "copied" ? <Check className="size-3.5" /> : <Copy className="size-3.5" />}
          <span role="status">{state === "copied" ? "Tersalin" : state === "failed" ? "Gagal menyalin" : "Salin"}</span>
        </Button>
      </div>
      <div className="-mx-4">
        <InfoList
          items={[
            { label: "Status", value: licenseStatusLabel(license.status) },
            { label: "Cabang", value: `${branch.name} · ${branch.umkmName}` },
            { label: "Durasi", value: license.duration_days ? `${license.duration_days} hari` : "—" },
            { label: "Diterbitkan", value: date(license.created_at) },
            { label: "Diaktifkan", value: date(license.activated_at) },
            { label: "Berlaku s/d", value: date(license.expires_at) + (left !== null && left >= 0 ? ` (sisa ${left} hari)` : "") },
            { label: "Pembayaran", value: payment ? `${payment.submittedAt} · ${formatRupiah(payment.amount)} · ${payment.method}` : "—" },
          ]}
        />
      </div>
      <div className="flex justify-end gap-2">
        {onRevoke && (
          <Button size="sm" variant="outline" onClick={onRevoke}>
            Nonaktifkan <DemoLock />
          </Button>
        )}
        <Button size="sm" variant="dark" onClick={onClose}>
          Tutup
        </Button>
      </div>
    </Modal>
  );
}
