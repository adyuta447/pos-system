import type { BranchItem } from "../data/mock";

export type UmkmGroup = { umkmName: string; branches: BranchItem[]; activeCount: number };

/** Kelompokkan cabang per UMKM, urut sesuai kemunculan pertama. `umkmNames` ikut tampil walau belum punya cabang. */
export function groupBranchesByUmkm(branches: BranchItem[], umkmNames: string[] = []): UmkmGroup[] {
  const groups = new Map<string, UmkmGroup>();
  for (const name of umkmNames) groups.set(name, { umkmName: name, branches: [], activeCount: 0 });
  for (const b of branches) {
    const g = groups.get(b.umkmName) ?? { umkmName: b.umkmName, branches: [], activeCount: 0 };
    g.branches.push(b);
    if (b.status === "Aktif") g.activeCount++;
    groups.set(b.umkmName, g);
  }
  return [...groups.values()];
}
