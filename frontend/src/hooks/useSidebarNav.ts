import { useMemo } from "react";
import { navFor, type UserRole } from "@/config/nav";
import { useMockDataMode } from "@/hooks/useMockDataMode";

interface UseSidebarNavProps {
  role: UserRole;
}

/** Grup navigasi beserta item yang boleh dilihat peran aktif; grup kosong dibuang. */
export function useSidebarNav({ role }: UseSidebarNavProps) {
  const mockData = useMockDataMode();
  return useMemo(() => navFor(role, mockData), [role, mockData]);
}
