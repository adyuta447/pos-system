import { useEffect } from "react";
import { DEMO_TOKEN, DEMO_USERS } from "@/lib/api/demo";
import { signIn, useSession } from "@/lib/session";

export type DemoRole = keyof typeof DEMO_USERS;

const enter = (role: DemoRole) => signIn({ accessToken: DEMO_TOKEN, user: DEMO_USERS[role] });

/** Role demo dashboard, dibaca dari sesi supaya ganti peran di dalam dashboard ikut tersinkron. */
export function useDemoRole() {
  const session = useSession();
  const demo = session?.accessToken === DEMO_TOKEN;
  const role = demo && session.user.role in DEMO_USERS ? (session.user.role as DemoRole) : null;

  // Pengunjung tanpa sesi demo langsung masuk sebagai owner (localStorage hanya ada setelah mount).
  useEffect(() => {
    if (session !== undefined && !role) enter("owner");
  }, [session, role]);

  return { role, select: enter };
}
