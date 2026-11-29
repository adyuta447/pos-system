import { getToken, signOut } from "@/lib/session";
import { createApiClient, type Envelope } from "./client";

export { ApiError, type Envelope, type PageMeta } from "./client";

export const api = createApiClient({
  baseURL: process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:8080/api/v1",
  getToken,
  // Sesi kosong membuat layout dashboard mengarah ke /login.
  onUnauthorized: signOut,
});

export async function get<T>(url: string, params?: Record<string, unknown>): Promise<Envelope<T>> {
  return (await api.get<Envelope<T>>(url, { params })).data;
}

export async function send<T>(method: "post" | "put" | "patch", url: string, body?: unknown): Promise<Envelope<T>> {
  return (await api.request<Envelope<T>>({ method, url, data: body })).data;
}

export async function upload<T>(url: string, form: FormData): Promise<Envelope<T>> {
  return (await api.post<Envelope<T>>(url, form)).data;
}

export async function getBlob(url: string): Promise<Blob> {
  return (await api.get<Blob>(url, { responseType: "blob" })).data;
}
