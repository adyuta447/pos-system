"use client";

import { AdminsView } from "@/components/organisms/admins/AdminsView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function UsersPage() {
  const d = useDashboardContext();

  return (
    <AdminsView
      admins={d.adminStore.admins}
      branches={d.branchStore.branches}
      currentRole={d.role}
      onSaveAdmin={d.adminStore.saveAdmin}
      onToggleStatus={d.adminStore.toggleStatus}
      onDeleteAdmin={d.adminStore.deleteAdmin}
    />
  );
}
