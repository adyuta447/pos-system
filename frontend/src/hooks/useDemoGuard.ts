import { DEMO_BLOCKED, DEMO_TOKEN } from "@/lib/api/demo";
import { useSession } from "@/lib/session";

/** Di sesi demo, aksi yang menyentuh uang, akun, atau lisensi diganti pesan "tidak tersedia". */
export function useDemoGuard() {
  const isDemo = useSession()?.accessToken === DEMO_TOKEN;
  function guard<A extends unknown[]>(action: (...args: A) => void): (...args: A) => void {
    // shortcut: alert bawaan seperti notifyUnavailable, ganti bersama-sama saat ada komponen toast.
    return isDemo ? () => window.alert(DEMO_BLOCKED) : action;
  }
  return { isDemo, guard };
}
