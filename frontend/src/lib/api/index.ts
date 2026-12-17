import { getSession, getToken, signIn, signOut } from "@/lib/session";
import { ApiError, createApiClient, type Envelope } from "./client";
import { DEMO_BLOCKED, DEMO_TOKEN, demoRequest } from "./demo";
import { MOCK_TOKEN, mockBlob, mockRequest } from "./mock";
import { createTokenRefresher } from "./session-refresh";

export { ApiError, type Envelope, type PageMeta } from "./client";

export const api = createApiClient({
  baseURL: process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:8080/api/v1",
  getToken,
  // Sesi kosong membuat layout dashboard mengarah ke /login.
  onUnauthorized: signOut,
});

const SKIP_REFRESH = new Set(["/auth/login", "/auth/refresh"]);

const ensureFreshToken = createTokenRefresher({
  getSession,
  saveSession: signIn,
  refreshToken: async () => {
    const res = await api.post<Envelope<{ access_token: string }>>("/auth/refresh");
    return res.data.data.access_token;
  },
});

async function refreshBefore(url: string) {
  if (!SKIP_REFRESH.has(url)) await ensureFreshToken();
}

/** Pengguna sesi demo (/demo), atau null untuk sesi sungguhan. */
function demoUser() {
  const session = getSession();
  return session?.accessToken === DEMO_TOKEN ? session.user : null;
}

// Hanya development, supaya build produksi tidak pernah memakai data palsu.
const MOCK = process.env.NEXT_PUBLIC_API_MOCK === "true" && process.env.NODE_ENV === "development";

/** Sesi API sungguhan yang tersisa dianggap belum login oleh mock. */
function mockUser() {
  const session = getSession();
  return session?.accessToken === MOCK_TOKEN ? session.user : null;
}

export async function get<T>(url: string, params?: Record<string, unknown>): Promise<Envelope<T>> {
  const demo = demoUser();
  if (demo) return demoRequest<T>("get", url, demo, params);
  if (MOCK) return mockRequest<T>("get", url, mockUser(), { params });
  await refreshBefore(url);
  return (await api.get<Envelope<T>>(url, { params })).data;
}

export async function send<T>(method: "post" | "put" | "patch", url: string, body?: unknown): Promise<Envelope<T>> {
  const demo = demoUser();
  if (demo) return demoRequest<T>(method, url, demo);
  if (MOCK) return mockRequest<T>(method, url, mockUser(), { body });
  await refreshBefore(url);
  return (await api.request<Envelope<T>>({ method, url, data: body })).data;
}

export async function upload<T>(url: string, form: FormData): Promise<Envelope<T>> {
  const demo = demoUser();
  if (demo) return demoRequest<T>("post", url, demo);
  if (MOCK) return mockRequest<T>("post", url, mockUser(), { body: form });
  await refreshBefore(url);
  return (await api.post<Envelope<T>>(url, form)).data;
}

export async function getBlob(url: string): Promise<Blob> {
  if (demoUser()) throw new ApiError(DEMO_BLOCKED, 403);
  if (MOCK) return mockBlob(url);
  await refreshBefore(url);
  return (await api.get<Blob>(url, { responseType: "blob" })).data;
}
