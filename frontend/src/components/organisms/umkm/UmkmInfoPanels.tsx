import { StatusBadge } from "@/components/atoms/StatusBadge";
import { InfoList } from "@/components/molecules/InfoList";
import { Panel } from "@/components/molecules/Panel";
import type { UmkmDetail } from "@/hooks/useUmkmDetail";

const status = (active: boolean) => <StatusBadge status={active ? "Aktif" : "Nonaktif"} />;

export function UmkmInfoPanels({ umkm, owner, branchCount }: { umkm: UmkmDetail["umkm"]; owner: UmkmDetail["owner"]; branchCount: number }) {
  return (
    <div className="grid gap-4 md:grid-cols-2">
      <Panel title="INFO UMKM" actions={status(umkm.is_active)}>
        <InfoList
          items={[
            { label: "Nama", value: umkm.name },
            { label: "Telepon", value: umkm.phone || "—", mono: true },
            { label: "Alamat", value: umkm.address || "—" },
            { label: "Jumlah cabang", value: String(branchCount) },
          ]}
        />
      </Panel>
      <Panel title="OWNER" actions={owner ? status(owner.is_active) : undefined}>
        {owner ? (
          <InfoList
            items={[
              { label: "Nama", value: owner.name },
              { label: "Email", value: owner.email },
              { label: "Jumlah UMKM", value: String(owner.umkm_count) },
            ]}
          />
        ) : (
          <p className="p-4 text-[13px] text-ink-2">Belum ada owner.</p>
        )}
      </Panel>
    </div>
  );
}
