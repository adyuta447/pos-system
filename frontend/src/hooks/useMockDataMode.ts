import { usesMockData } from "@/lib/api/mode";
import { useSession } from "@/lib/session";

/** Data contoh aktif di sesi /demo atau saat NEXT_PUBLIC_API_MOCK pada development. */
export function useMockDataMode(): boolean {
  return usesMockData(useSession()?.accessToken);
}
