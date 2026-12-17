import type { BranchItem } from "@/data/mock";
import { useApi } from "@/hooks/useApi";
import { toBranchItem, withLicense } from "@/lib/api/mappers";
import {
  getMyUmkm,
  getSettings,
  listAllLicenses,
  listBranchLicenses,
  listBranches,
  listMyUmkms,
  listOwners,
  listUmkmBranches,
  listUmkms,
} from "@/lib/api/resources";
import type { UmkmSummary } from "@/lib/groupBranches";
import type { ApiUser } from "@/lib/session";

type UmkmOption = UmkmSummary;

async function loadBranches(user: ApiUser): Promise<{ branches: BranchItem[]; umkmName: string; umkms: UmkmOption[] }> {
  if (user.role === "superadmin") {
    const [umkms, licenses, owners] = await Promise.all([listUmkms(), listAllLicenses(), listOwners()]);
    const perUmkm = await Promise.all(
      umkms.map(async (u) => (await listUmkmBranches(u.id)).map((b) => withLicense(toBranchItem(b, u.name), licenses))),
    );
    return {
      branches: perUmkm.flat(),
      umkmName: "",
      umkms: umkms.map((u) => ({ id: u.id, name: u.name, phone: u.phone, owner: owners.find((o) => o.id === u.owner_id) ?? null })),
    };
  }
  if (user.role === "branch_admin") {
    const umkm = await getMyUmkm();
    // /branches khusus owner; nama cabang admin diambil dari pengaturan cabangnya.
    const id = user.branch_id ?? "";
    const settings = await getSettings(id);
    const name = settings.store_name || "Cabang";
    return { branches: [{ ...toBranchItem({ id, umkm_id: umkm.id, name, address: settings.address, phone: settings.phone, is_active: true }, umkm.name) }], umkmName: umkm.name, umkms: [{ id: umkm.id, name: umkm.name }] };
  }
  // Owner bisa punya beberapa UMKM: cabang dari semua UMKM miliknya, diberi nama UMKM masing-masing.
  const [umkms, list] = await Promise.all([listMyUmkms(), listBranches()]);
  const umkmName = new Map(umkms.map((u) => [u.id, u.name]));
  const licenses = await Promise.all(list.map((b) => listBranchLicenses(b.id)));
  return {
    branches: list.map((b) => withLicense(toBranchItem(b, umkmName.get(b.umkm_id) ?? ""), licenses.flat())),
    umkmName: umkms.length === 1 ? umkms[0].name : "",
    umkms: umkms.map((u) => ({ id: u.id, name: u.name })),
  };
}

export function useBranchStore({ user }: { user: ApiUser }) {
  const q = useApi(`branches:${user.id}`, () => loadBranches(user));
  const branches = q.data?.branches ?? [];

  return { branches, umkms: q.data?.umkms ?? [], umkmName: q.data?.umkmName ?? "", loading: q.loading, error: q.error, reload: q.reload };
}
