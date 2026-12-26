import axios, { type AxiosInstance } from "axios";

export type PageMeta = { current_page: number; per_page: number; total: number; last_page: number };

export type Envelope<T> = { message: string; data: T; status: number; meta?: PageMeta };

export class ApiError extends Error {
  status: number;
  fieldErrors?: Record<string, string[]>;

  constructor(message: string, status: number, fieldErrors?: Record<string, string[]>) {
    super(message);
    this.name = "ApiError";
    this.status = status;
    this.fieldErrors = fieldErrors;
  }
}

export function toApiError(err: unknown): ApiError {
  if (err instanceof ApiError) return err;
  const res = axios.isAxiosError(err) ? err.response : undefined;
  if (!res) return new ApiError("Tidak dapat terhubung ke server.", 0);
  // Backend menaruh `errors` di level atas; `data.errors` adalah format lama.
  const body = res.data as
    | (Partial<Envelope<{ errors?: Record<string, string[]> } | null>> & { errors?: Record<string, string[]> })
    | undefined;
  return new ApiError(body?.message ?? `Permintaan gagal (${res.status}).`, res.status, body?.errors ?? body?.data?.errors);
}

interface ApiClientOptions {
  baseURL: string;
  getToken: () => string | null;
  onUnauthorized: () => void;
}

export function createApiClient({ baseURL, getToken, onUnauthorized }: ApiClientOptions): AxiosInstance {
  const client = axios.create({ baseURL });
  client.interceptors.request.use((config) => {
    const token = getToken();
    if (token) config.headers.Authorization = `Bearer ${token}`;
    return config;
  });
  client.interceptors.response.use(undefined, (err: unknown) => {
    const apiErr = toApiError(err);
    if (apiErr.status === 401) onUnauthorized();
    return Promise.reject(apiErr);
  });
  return client;
}

/** 401 (token tidak berlaku) atau 403 dari /auth/me (akun/UMKM/cabang nonaktif): sesi harus diakhiri. */
export function isSessionInvalid(err: unknown): boolean {
  return err instanceof ApiError && (err.status === 401 || err.status === 403);
}
