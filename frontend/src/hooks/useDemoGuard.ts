import { DEMO_TOKEN } from "@/lib/api/demo";
import { openDemoNotice } from "@/lib/demoNotice";
import { useSession } from "@/lib/session";

/** Di sesi demo, aksi yang menyentuh uang, akun, atau lisensi diganti pesan "tidak tersedia". */
export function useDemoGuard() {
  const isDemo = useSession()?.accessToken === DEMO_TOKEN;
  function guard<A extends unknown[]>(action: (...args: A) => void): (...args: A) => void {
    return isDemo ? openDemoNotice : action;
  }
  return { isDemo, guard };
}
