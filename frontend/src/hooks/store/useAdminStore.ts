import type { UserRole } from "@/config/nav";
import type { AdminAccount } from "@/data/mock";
import { notifyUnavailable } from "@/lib/api/resources";

interface AdminSavePayload {
  id?: string;
  name: string;
  email: string;
  role: UserRole;
  branchId: string;
  password?: string;
}

const NO_ADMINS: AdminAccount[] = [];

/** Daftar admin web belum punya endpoint list; simpan/ubah/hapus memberi tahu belum tersedia. */
export function useAdminStore() {
  return {
    admins: NO_ADMINS,
    saveAdmin: notifyUnavailable as (payload: AdminSavePayload) => void,
    toggleStatus: notifyUnavailable as (id: string) => void,
    deleteAdmin: notifyUnavailable as (id: string) => void,
  };
}
