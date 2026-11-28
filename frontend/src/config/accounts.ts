import type { UserRole } from "./nav";

export type DemoAccount = { email: string; role: UserRole };

// shortcut: akun demo di sisi klien, ganti dengan endpoint login backend saat API auth siap.
export const DEMO_PASSWORD = "demo1234";

export const DEMO_ACCOUNTS: DemoAccount[] = [
  { email: "owner@posumkm.id", role: "owner" },
  { email: "kemang@posumkm.id", role: "branch_admin" },
  { email: "superadmin@posumkm.id", role: "superadmin" },
];

export function findAccount(email: string, password: string): DemoAccount | null {
  const normalized = email.trim().toLowerCase();
  const account = DEMO_ACCOUNTS.find((a) => a.email === normalized);
  return account && password === DEMO_PASSWORD ? account : null;
}
