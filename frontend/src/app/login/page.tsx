"use client";

import { ArrowLeft, ArrowRight, CircleAlert } from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState, type FormEvent } from "react";
import { Button } from "@/components/atoms/Button";
import { TextInput } from "@/components/atoms/TextInput";
import { FormField } from "@/components/molecules/FormField";
import { Wordmark } from "@/components/organisms/landing/Wordmark";
import { DEMO_ACCOUNTS, DEMO_PASSWORD, findAccount } from "@/config/accounts";
import { homeFor, pathFor, ROLE_META } from "@/config/nav";
import { signIn, useSession } from "@/lib/session";

export default function LoginPage() {
  const router = useRouter();
  const session = useSession();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (session) router.replace(pathFor(homeFor(session.role)));
  }, [session, router]);

  function submit(e: FormEvent) {
    e.preventDefault();
    const account = findAccount(email, password);
    if (!account) {
      setError("Email atau kata sandi salah.");
      return;
    }
    signIn({ email: account.email, role: account.role });
  }

  return (
    <main className="flex min-h-dvh flex-col bg-canvas px-4 py-6">
      <div className="mx-auto flex w-full max-w-[400px] flex-1 flex-col justify-center gap-6">
        <div className="flex items-center justify-between">
          <Link href="/" aria-label="Kembali ke beranda">
            <Wordmark />
          </Link>
          <Link href="/" className="inline-flex items-center gap-1.5 text-[12.5px] text-ink-3 hover:text-ink">
            <ArrowLeft className="size-3.5" strokeWidth={1.75} aria-hidden />
            Beranda
          </Link>
        </div>

        <section className="tray animate-page-in">
          <form onSubmit={submit} className="inner-card space-y-4 p-6" noValidate>
            <div>
              <h1 className="text-[22px] font-medium tracking-[-0.02em] text-ink">Masuk ke dashboard</h1>
              <p className="mt-1 text-[13px] text-ink-3">Untuk owner, admin cabang, dan superadmin.</p>
            </div>

            <FormField label="Email" htmlFor="email">
              <TextInput
                id="email"
                type="email"
                autoComplete="email"
                value={email}
                onChange={(e) => {
                  setEmail(e.target.value);
                  setError(null);
                }}
                placeholder="nama@usaha.id"
                required
              />
            </FormField>
            <FormField label="Kata sandi" htmlFor="password">
              <TextInput
                id="password"
                type="password"
                autoComplete="current-password"
                value={password}
                onChange={(e) => {
                  setPassword(e.target.value);
                  setError(null);
                }}
                required
              />
            </FormField>

            {error && (
              <p role="alert" className="flex items-center gap-1.5 rounded-sm2 bg-muted px-2.5 py-2 text-[12.5px] text-ink">
                <CircleAlert className="size-3.5 shrink-0 text-warning-ink" strokeWidth={2} aria-hidden />
                {error}
              </p>
            )}

            <Button type="submit" variant="dark" className="w-full">
              Masuk
              <ArrowRight className="size-3.5" strokeWidth={2} aria-hidden />
            </Button>
          </form>

          <div className="px-3 pb-2 pt-3">
            <p className="label-mono text-ink-3">Akun demo</p>
            <ul className="mt-2 space-y-1">
              {DEMO_ACCOUNTS.map((a) => (
                <li key={a.email}>
                  <button
                    type="button"
                    onClick={() => {
                      setEmail(a.email);
                      setPassword(DEMO_PASSWORD);
                      setError(null);
                    }}
                    className="flex w-full cursor-pointer items-center justify-between gap-3 rounded-sm2 px-2 py-1.5 text-left hover:bg-hover"
                  >
                    <span className="truncate font-mono text-[12px] text-ink">{a.email}</span>
                    <span className="shrink-0 text-[12px] text-ink-3">{ROLE_META[a.role].title}</span>
                  </button>
                </li>
              ))}
            </ul>
            <p className="mt-2 px-2 text-[12px] text-ink-3">
              Kata sandi semua akun demo: <span className="font-mono text-ink-2">{DEMO_PASSWORD}</span>
            </p>
          </div>
        </section>
      </div>
    </main>
  );
}
