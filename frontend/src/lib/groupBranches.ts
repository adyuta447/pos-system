import type { BranchItem } from "../types/pos";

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

export type UmkmSummary = { id: string; name: string; phone?: string; owner?: { name: string; email: string } | null };
export type UmkmRow = Required<UmkmSummary> & { branchCount: number; activeCount: number };

/** Baris daftar UMKM superadmin. Dikunci ke id: nama UMKM milik owner berbeda bisa sama. */
export function umkmRows(umkms: UmkmSummary[], branches: BranchItem[]): UmkmRow[] {
  return umkms.map(({ id, name, phone = "", owner = null }) => {
    const own = branches.filter((b) => b.umkmId === id);
    return { id, name, phone, owner, branchCount: own.length, activeCount: own.filter((b) => b.status === "Aktif").length };
  });
}
