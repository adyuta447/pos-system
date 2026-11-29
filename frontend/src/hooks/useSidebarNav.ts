import { useMemo } from "react";
import { canAccess, NAV, type UserRole } from "@/config/nav";

interface UseSidebarNavProps {
  role: UserRole;
}

/** Grup navigasi beserta item yang boleh dilihat peran aktif; grup kosong dibuang. */
export function useSidebarNav({ role }: UseSidebarNavProps) {
  return useMemo(
    () =>
      NAV.map((group) => ({ ...group, items: group.items.filter((item) => canAccess(role, item.id)) })).filter(
        (group) => group.items.length > 0,
      ),
    [role],
  );
}
