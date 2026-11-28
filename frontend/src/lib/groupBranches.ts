import type { BranchItem } from "../data/mock";

export type UmkmGroup = { umkmName: string; branches: BranchItem[]; activeCount: number };

/** Kelompokkan cabang per UMKM, urut sesuai kemunculan pertama. */
export function groupBranchesByUmkm(branches: BranchItem[]): UmkmGroup[] {
  const groups = new Map<string, UmkmGroup>();
  for (const b of branches) {
    const g = groups.get(b.umkmName) ?? { umkmName: b.umkmName, branches: [], activeCount: 0 };
    g.branches.push(b);
    if (b.status === "Aktif") g.activeCount++;
    groups.set(b.umkmName, g);
  }
  return [...groups.values()];
}
