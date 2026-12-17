import { useMemo } from "react";
import { navFor, type UserRole } from "@/config/nav";

interface UseSidebarNavProps {
  role: UserRole;
}

/** Grup navigasi beserta item yang boleh dilihat peran aktif; grup kosong dibuang. */
export function useSidebarNav({ role }: UseSidebarNavProps) {
  return useMemo(() => navFor(role), [role]);
}
