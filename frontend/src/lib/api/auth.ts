import type { ApiUser, Session } from "@/lib/session";
import { get, send } from "./index";

export async function login(email: string, password: string): Promise<Session> {
  const res = await send<{ access_token: string; user: ApiUser }>("post", "/auth/login", { email, password });
  return { accessToken: res.data.access_token, user: res.data.user };
}

export async function fetchMe(): Promise<ApiUser> {
  return (await get<ApiUser>("/auth/me")).data;
}
