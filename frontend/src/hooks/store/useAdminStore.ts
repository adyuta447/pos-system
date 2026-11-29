import type { UserRole } from "@/config/nav";
import type { AdminAccount } from "@/data/mock";
import { useApi } from "@/hooks/useApi";
import { toBranchAdminAccount, toOwnerAccount } from "@/lib/api/mappers";
import { createBranchAdmin, createOwner, listBranchAdmins, listOwners, notifyUnavailable } from "@/lib/api/resources";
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

/** Akun yang dikelola peran ini: superadmin → owner, owner → admin cabang. */
async function loadAccounts(role: UserRole): Promise<AdminAccount[]> {
  return role === "superadmin"
    ? (await listOwners()).map(toOwnerAccount)
    : (await listBranchAdmins()).map(toBranchAdminAccount);
}

/**
 * Superadmin mendaftarkan owner (`/admin/owners`); owner membuat admin cabang (`/branches/:id/web-users`).
 * Mengubah, menonaktifkan, dan menghapus akun belum punya endpoint.
 */
export function useAdminStore({ user }: { user: ApiUser }) {
  const canManage = user.role === "superadmin" || user.role === "owner";
  const q = useApi(canManage ? `accounts:${user.role}:${user.id}` : null, () => loadAccounts(user.role));

  async function saveAdmin(payload: AdminSavePayload) {
    if (payload.id || !payload.password) return notifyUnavailable();
    const account = { name: payload.name, email: payload.email, password: payload.password };
    try {
      if (user.role === "superadmin" && payload.role === "owner") await createOwner(account);
      else if (user.role === "owner" && payload.role === "branch_admin") await createBranchAdmin(payload.branchId, account);
      else return notifyUnavailable();
      q.reload();
    } catch (err) {
      window.alert((err as Error).message);
    }
  }

  return {
    admins: q.data ?? NO_ADMINS,
    loading: q.loading,
    error: q.error,
    reload: q.reload,
    saveAdmin,
    toggleStatus: notifyUnavailable as (id: string) => void,
    deleteAdmin: notifyUnavailable as (id: string) => void,
  };
}
