"use client";

import { createContext, useContext, type ReactNode } from "react";
import type { Dashboard } from "./useDashboard";

const DashboardContext = createContext<Dashboard | null>(null);

/** Membagikan state dashboard dari layout ke setiap halaman. */
export function DashboardProvider({ value, children }: { value: Dashboard; children: ReactNode }) {
  return <DashboardContext.Provider value={value}>{children}</DashboardContext.Provider>;
}

export function useDashboardContext(): Dashboard {
  const value = useContext(DashboardContext);
  if (!value) throw new Error("useDashboardContext must be used inside DashboardProvider");
  return value;
}
