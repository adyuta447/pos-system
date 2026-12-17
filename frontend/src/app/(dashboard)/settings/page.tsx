"use client";

import { LoadState } from "@/components/molecules/LoadState";
import { SettingsView } from "@/components/organisms/system/SettingsView";
import { useApi } from "@/hooks/useApi";
import { useDashboardContext } from "@/hooks/useDashboardContext";
import { settingsInfo } from "@/lib/api/mappers";
import { getSettings } from "@/lib/api/resources";

export default function SettingsPage() {
  const { role, user, branchId } = useDashboardContext();
  // Pengaturan berlaku per cabang: cabang admin sendiri, atau cabang yang dipilih owner.
  const settingsBranch = role === "branch_admin" ? user.branch_id : branchId;
  const q = useApi(settingsBranch ? `settings:${settingsBranch}` : null, () => getSettings(settingsBranch!));

  return (
    <LoadState loading={q.loading} error={q.error} onRetry={q.reload}>
      <SettingsView role={role} info={settingsInfo(q.data ?? null)} />
    </LoadState>
  );
}
