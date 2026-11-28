"use client";

import { SettingsView } from "@/components/organisms/system/SettingsView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function SettingsPage() {
  return <SettingsView role={useDashboardContext().role} />;
}
