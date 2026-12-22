import { DEMO_TOKEN } from "./demo.ts";
import { MOCK_TOKEN } from "./mock.ts";

/** Mode mock API hanya untuk development; build produksi selalu memakai backend asli. */
export const MOCK_API_ENABLED = process.env.NEXT_PUBLIC_API_MOCK === "true" && process.env.NODE_ENV === "development";

/** Sesi /demo atau sesi mock API development memakai data contoh. */
export function usesMockData(token: string | null | undefined, mockApi = MOCK_API_ENABLED): boolean {
  return token === DEMO_TOKEN || (mockApi && token === MOCK_TOKEN);
}
