import { useRouter } from "next/navigation";
import { useEffect, useState, type FormEvent } from "react";
import { DEMO_PASSWORD, findAccount, type DemoAccount } from "@/config/accounts";
import { homeFor, pathFor } from "@/config/nav";
import { signIn, useSession } from "@/lib/session";

/** State form login demo; mengarahkan ke dashboard begitu sesi ada. */
export function useLoginForm() {
  const router = useRouter();
  const session = useSession();
  const [email, setEmailValue] = useState("");
  const [password, setPasswordValue] = useState("");
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (session) router.replace(pathFor(homeFor(session.role)));
  }, [session, router]);

  function setEmail(value: string) {
    setEmailValue(value);
    setError(null);
  }

  function setPassword(value: string) {
    setPasswordValue(value);
    setError(null);
  }

  function fillDemo(account: DemoAccount) {
    setEmail(account.email);
    setPassword(DEMO_PASSWORD);
  }

  function submit(e: FormEvent) {
    e.preventDefault();
    const account = findAccount(email, password);
    if (!account) {
      setError("Email atau kata sandi salah.");
      return;
    }
    signIn({ email: account.email, role: account.role });
  }

  return { email, password, error, setEmail, setPassword, fillDemo, submit };
}
