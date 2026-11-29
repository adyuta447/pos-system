import type { UserRole } from "@/config/nav";
import type { AdminAccount } from "@/data/mock";
import { useApi } from "@/hooks/useApi";
import { toOwnerAccount } from "@/lib/api/mappers";
import { createOwner, listOwners, notifyUnavailable } from "@/lib/api/resources";
import type { ApiUser } from "@/lib/session";

interface AdminSavePayload {
  id?: string;
  name: string;
  email: string;
  role: UserRole;
  branchId: string;
  password?: string;
}

const NO_ADMINS: AdminAccount[] = [];

/**
 * Superadmin: daftar dan pendaftaran owner lewat `/admin/owners`.
 * Mengubah, menonaktifkan, dan menghapus akun belum punya endpoint.
 */
export function useAdminStore({ user }: { user: ApiUser }) {
  const q = useApi(user.role === "superadmin" ? `owners:${user.id}` : null, listOwners);

  async function saveAdmin(payload: AdminSavePayload) {
    if (user.role !== "superadmin" || payload.id || payload.role !== "owner" || !payload.password) {
      return notifyUnavailable();
    }
    try {
      await createOwner({ name: payload.name, email: payload.email, password: payload.password });
      q.reload();
    } catch (err) {
      window.alert((err as Error).message);
    }
  }

  return {
    admins: q.data ? q.data.map(toOwnerAccount) : NO_ADMINS,
    loading: q.loading,
    error: q.error,
    reload: q.reload,
    saveAdmin,
    toggleStatus: notifyUnavailable as (id: string) => void,
    deleteAdmin: notifyUnavailable as (id: string) => void,
  };
}
