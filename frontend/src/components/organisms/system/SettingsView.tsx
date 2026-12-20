import { InfoList } from "@/components/molecules/InfoList";
import { Panel } from "@/components/molecules/Panel";
import type { UserRole } from "@/config/nav";
import { ROLE_LABELS } from "@/config/roles";

interface SettingsViewProps {
  role: UserRole;
  /** Pajak dan metode bayar cabang terpilih; null = belum ada satu cabang yang dipilih. */
  info: { tax: string; methods: string } | null;
}

const SCOPE_LABELS: Record<UserRole, string> = {
  superadmin: "Seluruh UMKM, Lisensi, Admin, dan Log",
  owner: "Seluruh Cabang UMKM Milik Sendiri",
  branch_admin: "Khusus Cabang Sendiri",
};

export function SettingsView({ role, info }: SettingsViewProps) {
  const deviceInfo = [
    { label: "Aplikasi Kasir Tablet", value: "Flutter (SQLite Drift)" },
    { label: "Metode Pembayaran", value: info?.methods ?? "Belum ada data" },
    { label: "Pajak Cabang", value: info?.tax ?? "Belum ada data", mono: true },
  ];
  return (
    <div className="grid gap-3.5 md:grid-cols-2">
      <Panel title="INFORMASI AKUN DAN HAK AKSES">
        <InfoList
          items={[
            { label: "Peran Aktif", value: ROLE_LABELS[role] },
            { label: "Cakupan Data", value: SCOPE_LABELS[role] },
            { label: "Biaya Langganan", value: "Rp30.000 / bulan / cabang", mono: true },
          ]}
        />
      </Panel>
      <Panel title="INTEGRASI PERANGKAT KASIR">
        <InfoList items={deviceInfo} />
      </Panel>
    </div>
  );
}
