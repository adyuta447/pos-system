import { useMemo, useState } from "react";
import type { BranchItem } from "@/data/mock";
import { groupBranchesByUmkm } from "@/lib/groupBranches";

/** State tabel UMKM: baris yang dibuka dan umpan balik salin kunci lisensi. */
export function useBranchesView(branches: BranchItem[], umkmNames: string[] = []) {
  const groups = useMemo(() => groupBranchesByUmkm(branches, umkmNames), [branches, umkmNames]);
  const [expanded, setExpanded] = useState<Set<string>>(new Set());
  const [copied, setCopied] = useState<{ id: string; ok: boolean } | null>(null);

  function toggle(umkmName: string) {
    setExpanded((prev) => {
      const next = new Set(prev);
      if (next.has(umkmName)) next.delete(umkmName);
      else next.add(umkmName);
      return next;
    });
  }

  function copyKey(branch: BranchItem) {
    navigator.clipboard.writeText(branch.licenseKey).then(
      () => setCopied({ id: branch.id, ok: true }),
      () => setCopied({ id: branch.id, ok: false }),
    );
    setTimeout(() => setCopied((c) => (c?.id === branch.id ? null : c)), 2000);
  }

  return { groups, isOpen: (name: string) => expanded.has(name), toggle, copied, copyKey };
}
