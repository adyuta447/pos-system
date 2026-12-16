"use client";

import { useMemo, useState } from "react";
import { LoadState } from "@/components/molecules/LoadState";
import { BranchFormDialog, type BranchFormValues } from "@/components/organisms/system/BranchFormDialog";
import { BranchesView } from "@/components/organisms/system/BranchesView";
import { PaymentFormDialog } from "@/components/organisms/system/PaymentFormDialog";
import { PaymentHistoryDialog } from "@/components/organisms/system/PaymentHistoryDialog";
import { UmkmFormDialog, type UmkmFormValues } from "@/components/organisms/system/UmkmFormDialog";
import { UmkmListPanel } from "@/components/organisms/system/UmkmListPanel";
import type { BranchItem } from "@/data/mock";
import { useDashboardContext } from "@/hooks/useDashboardContext";
import { useDemoGuard } from "@/hooks/useDemoGuard";
import { createBranch, createUmkm } from "@/lib/api/resources";
import { umkmRows } from "@/lib/groupBranches";

export default function BranchesPage() {
  const { branchStore, role } = useDashboardContext();
  const { guard } = useDemoGuard();
  const [dialog, setDialog] = useState<"umkm" | "branch" | null>(null);
  const [payment, setPayment] = useState<{ kind: "pay" | "history"; branch: BranchItem } | null>(null);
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
      {role === "superadmin" ? (
        <UmkmListPanel rows={umkmRows(branchStore.umkms, branchStore.branches)} />
      ) : (
        <BranchesView
          branches={branchStore.branches}
          umkmNames={umkmNames}
          onAddUmkm={isOwner ? guard(() => setDialog("umkm")) : undefined}
          // Cabang selalu milik satu UMKM: tombolnya baru ada setelah owner punya UMKM.
          onAddBranch={isOwner && branchStore.umkms.length > 0 ? guard(() => setDialog("branch")) : undefined}
          onPay={isOwner ? guard((branch: BranchItem) => setPayment({ kind: "pay", branch })) : undefined}
          onHistory={isOwner ? (branch) => setPayment({ kind: "history", branch }) : undefined}
        />
      )}
      {payment?.kind === "pay" && <PaymentFormDialog branch={payment.branch} onClose={() => setPayment(null)} />}
      {payment?.kind === "history" && <PaymentHistoryDialog branch={payment.branch} onClose={() => setPayment(null)} />}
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
