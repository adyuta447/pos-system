"use client";

import { useMemo, useState } from "react";
import { LoadState } from "@/components/molecules/LoadState";
import { BranchFormDialog, type BranchFormValues } from "@/components/organisms/system/BranchFormDialog";
import { BranchesView } from "@/components/organisms/system/BranchesView";
import { UmkmFormDialog, type UmkmFormValues } from "@/components/organisms/system/UmkmFormDialog";
import { useDashboardContext } from "@/hooks/useDashboardContext";
import { createBranch, createUmkm } from "@/lib/api/resources";

export default function BranchesPage() {
  const { branchStore, role } = useDashboardContext();
  const [dialog, setDialog] = useState<"umkm" | "branch" | null>(null);
  const isOwner = role === "owner";
  const umkmNames = useMemo(() => branchStore.umkms.map((u) => u.name), [branchStore.umkms]);

  async function save(action: () => Promise<unknown>) {
    try {
      await action();
      setDialog(null);
      branchStore.reload();
    } catch (err) {
      window.alert((err as Error).message);
    }
  }

  return (
    <LoadState loading={branchStore.loading} error={branchStore.error} onRetry={branchStore.reload}>
      <BranchesView
        branches={branchStore.branches}
        umkmNames={umkmNames}
        role={role}
        onToggleLicense={branchStore.toggleLicense}
        onAddUmkm={isOwner ? () => setDialog("umkm") : undefined}
        // Cabang selalu milik satu UMKM: tombolnya baru ada setelah owner punya UMKM.
        onAddBranch={isOwner && branchStore.umkms.length > 0 ? () => setDialog("branch") : undefined}
      />
      {dialog === "umkm" && (
        <UmkmFormDialog onClose={() => setDialog(null)} onSave={(v: UmkmFormValues) => save(() => createUmkm(v))} />
      )}
      {dialog === "branch" && (
        <BranchFormDialog
          umkms={branchStore.umkms}
          onClose={() => setDialog(null)}
          onSave={(v: BranchFormValues) =>
            save(() => createBranch({ umkm_id: v.umkmId, name: v.name, address: v.address, phone: v.phone }))
          }
        />
      )}
    </LoadState>
  );
}
