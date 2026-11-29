"use client";

import { ArrowRight, CircleAlert } from "lucide-react";
import { pillClass } from "@/components/atoms/PillLink";
import { DemoAccountList } from "@/components/molecules/DemoAccountList";
import { LandingField } from "@/components/molecules/LandingField";
import { DEMO_ACCOUNTS, DEMO_PASSWORD } from "@/config/accounts";
import { useLoginForm } from "@/hooks/useLoginForm";

export function LoginForm() {
  const form = useLoginForm();

  return (
    <section className="animate-page-in w-full rounded-[32px] border border-lp-border bg-white p-6 shadow-lp-pricing sm:p-8">
      <form onSubmit={form.submit} className="flex flex-col gap-5" noValidate>
        <LandingField
          id="email"
          label="Email"
          type="email"
          autoComplete="email"
          inputMode="email"
          placeholder="nama@usaha.id"
          required
          value={form.email}
          onValueChange={form.setEmail}
        />
        <LandingField
          id="password"
          label="Kata sandi"
          type="password"
          autoComplete="current-password"
          required
          value={form.password}
          onValueChange={form.setPassword}
        />

        {form.error && (
          <p role="alert" className="animate-pop-in flex items-center gap-2 rounded-2xl bg-lp-grey px-4 py-3 text-[14px] text-lp-text">
            <CircleAlert className="size-4 shrink-0 text-warning-ink" strokeWidth={2} aria-hidden />
            {form.error}
          </p>
        )}

        <button type="submit" className={pillClass("primary", "group mt-1 w-full")}>
          Masuk
          <ArrowRight className="size-4 transition-transform group-hover:translate-x-1" strokeWidth={2} aria-hidden />
        </button>
      </form>

      <div className="mt-6">
        <DemoAccountList accounts={DEMO_ACCOUNTS} password={DEMO_PASSWORD} onPick={form.fillDemo} />
      </div>
    </section>
  );
}
