import type { UserRole } from "@/config/nav";
import type { BranchItem } from "@/data/mock";
import type { PickerOption } from "@/hooks/useBranchPicker";
import { UMKM_SCOPE } from "@/lib/scope";

interface UseWorkspaceSwitcherProps {
  role: UserRole;
  branches: BranchItem[];
  selectedBranchId: string;
}

export function useWorkspaceSwitcher({ role, branches, selectedBranchId }: UseWorkspaceSwitcherProps) {
  const activeBranch = branches.find((b) => b.id === selectedBranchId);
  // Superadmin mengelola banyak UMKM: cukup pilih UMKM-nya, cabang ikut semua.
  const umkms = [...new Set(branches.map((b) => b.umkmName))];
  const branchCount = (umkm: string) => branches.filter((b) => b.umkmName === umkm).length;
  const activeUmkm = selectedBranchId.startsWith(UMKM_SCOPE)
    ? selectedBranchId.slice(UMKM_SCOPE.length)
    : null;

  const allOption: PickerOption =
    role === "superadmin"
      ? { value: "all", label: `Semua UMKM (${umkms.length})` }
      : { value: "all", label: `Semua Cabang (${branches.length})` };

  // Owner: cabang dikelompokkan per UMKM dengan kota dan status lisensi. Superadmin: cukup pilih UMKM.
  const options: PickerOption[] =
    role === "superadmin"
      ? umkms.map((u) => ({ value: `${UMKM_SCOPE}${u}`, label: u, hint: `${branchCount(u)} cabang` }))
      : branches.map((b) => ({ value: b.id, label: b.name, hint: b.city, group: b.umkmName, status: b.status }));

  const primaryTitle =
    role === "branch_admin"
      ? (branches[0]?.umkmName ?? "")
      : activeUmkm || activeBranch?.umkmName || (role === "superadmin" ? "Semua UMKM" : "Semua Cabang");

  const secondarySubtitle =
    role === "branch_admin"
      ? (branches[0]?.name ?? "")
      : activeUmkm
        ? `${branchCount(activeUmkm)} Cabang Aktif`
        : (activeBranch?.name ?? `${branches.length} Cabang Aktif`);

  return {
    // Satu cabang saja tidak perlu pemilih.
    canFilterBranch: (role === "superadmin" || role === "owner") && branches.length > 1,
    filterLabel: role === "superadmin" ? "Filter UMKM" : "Filter cabang",
    searchPlaceholder: role === "superadmin" ? "Cari UMKM…" : "Cari cabang, UMKM, atau kota…",
    allOption,
    options,
    primaryTitle,
    secondarySubtitle,
  };
}
