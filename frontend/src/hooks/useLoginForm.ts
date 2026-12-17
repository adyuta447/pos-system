import { useRouter } from "next/navigation";
import { useEffect, useState, type FormEvent } from "react";
import { homeFor, pathFor } from "@/config/nav";
import { ApiError } from "@/lib/api";
import { login } from "@/lib/api/auth";
import { signIn, useSession } from "@/lib/session";

/** State form login; mengarahkan ke dashboard begitu sesi ada. */
export function useLoginForm() {
  const router = useRouter();
  const session = useSession();
  const [email, setEmailValue] = useState("");
  const [password, setPasswordValue] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => {
    if (session) router.replace(pathFor(homeFor(session.user.role)));
  }, [session, router]);

  function setEmail(value: string) {
    setEmailValue(value);
    setError(null);
  }

  function setPassword(value: string) {
    setPasswordValue(value);
    setError(null);
  }

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (submitting) return;
    setSubmitting(true);
    try {
      signIn(await login(email.trim(), password));
    } catch (err) {
      setError(err instanceof ApiError && err.status === 401 ? "Email atau kata sandi salah." : (err as Error).message);
    } finally {
      setSubmitting(false);
    }
  }

  return { email, password, error, submitting, setEmail, setPassword, submit };
}
