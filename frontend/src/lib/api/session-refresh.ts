import type { Session } from "../session";
import { shouldRefreshToken } from "./token.ts";

interface TokenRefresherOptions {
  getSession: () => Session | null;
  saveSession: (session: Session) => void;
  refreshToken: (token: string) => Promise<string>;
  now?: () => number;
}

/** Request paralel berbagi satu refresh; token baru hanya disimpan bila sesi belum berganti. */
export function createTokenRefresher({
  getSession,
  saveSession,
  refreshToken,
  now = Date.now,
}: TokenRefresherOptions): () => Promise<void> {
  let inflight: Promise<void> | null = null;

  return async function ensureFreshToken(): Promise<void> {
    const session = getSession();
    if (!session || !shouldRefreshToken(session.accessToken, now())) return;
    if (!inflight) {
      const token = session.accessToken;
      inflight = (async () => {
        try {
          let nextToken: string;
          try {
            nextToken = await refreshToken(token);
          } catch (err) {
            const status = (err as { status?: unknown } | null)?.status;
            if (status === 401 || status === 403) throw err;
            return;
          }
          const current = getSession();
          if (current && current.accessToken === token) {
            saveSession({ ...current, accessToken: nextToken });
          }
        } finally {
          inflight = null;
        }
      })();
    }
    await inflight;
  };
}
