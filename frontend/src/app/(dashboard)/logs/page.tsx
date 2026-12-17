"use client";

import { LogsView } from "@/components/organisms/system/LogsView";
import { useDashboardContext } from "@/hooks/useDashboardContext";

export default function LogsPage() {
  return <LogsView logs={useDashboardContext().logs} />;
}
