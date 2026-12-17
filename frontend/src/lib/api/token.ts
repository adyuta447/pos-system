const DEMO_TOKEN = "demo";
const MOCK_TOKEN = "mock";
const REFRESH_WINDOW_SECONDS = 5 * 60;

export function decodeJwtPayload(token: string): Record<string, unknown> | null {
  const parts = token.split(".");
  if (parts.length !== 3 || !parts[1]) return null;
  try {
    const base64 = parts[1].replace(/-/g, "+").replace(/_/g, "/").padEnd(Math.ceil(parts[1].length / 4) * 4, "=");
    const binary = atob(base64);
    const bytes = Uint8Array.from(binary, (c) => c.charCodeAt(0));
    const payload: unknown = JSON.parse(new TextDecoder().decode(bytes));
    return payload && typeof payload === "object" && !Array.isArray(payload) ? (payload as Record<string, unknown>) : null;
  } catch {
    return null;
  }
}

/** Refresh bila sisa masa berlaku token <= min(5 menit, setengah umur token). */
export function shouldRefreshToken(token: string, now = Date.now()): boolean {
  if (!token || token === DEMO_TOKEN || token === MOCK_TOKEN) return false;
  const payload = decodeJwtPayload(token);
  if (!payload) return false;
  const { exp, iat } = payload;
  if (typeof exp !== "number" || typeof iat !== "number" || !Number.isFinite(exp) || !Number.isFinite(iat)) return false;
  const lifetime = exp - iat;
  if (lifetime <= 0) return false;
  const remaining = exp - now / 1000;
  if (remaining <= 0) return false;
  return remaining <= Math.min(REFRESH_WINDOW_SECONDS, lifetime / 2);
}
