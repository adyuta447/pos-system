import type { BranchItem } from "../types/pos";

/** Nama UMKM pemilik cabang; "-" bila cabang tidak ditemukan di daftar. */
export function umkmOfBranch(branchId: string, branches: Pick<BranchItem, "id" | "umkmName">[]): string {
  return branches.find((b) => b.id === branchId)?.umkmName ?? "-";
}
