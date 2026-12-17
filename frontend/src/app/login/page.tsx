import { HeroBackdrop } from "@/components/organisms/landing/HeroBackdrop";
import { LandingNavbar } from "@/components/organisms/landing/LandingNavbar";
import { LoginForm } from "@/components/organisms/landing/LoginForm";
import type { Metadata } from "next";

export const metadata: Metadata = {
  title: "Masuk — Bayarin",
};

// Next.js mewajibkan default export untuk file page.
export default function LoginPage() {
  return (
    <div className="relative min-h-dvh shrink-0 grow overflow-x-clip bg-gradient-to-b from-white to-tray leading-normal">
      <HeroBackdrop />
      <div className="relative">
        <LandingNavbar />

        <main className="flex justify-center px-4 pb-16 pt-10 md:pt-16">
          <div className="flex w-full max-w-[480px] flex-col items-center gap-8">
            <div className="animate-page-in flex flex-col items-center gap-4 text-center">
              <h1 className="text-[36px] font-medium leading-[1.2] tracking-[-0.01em] text-lp-text sm:text-[48px]">
                Masuk ke Dashboard
              </h1>
              <p className="text-[16px] leading-[1.5] tracking-[-0.01em] text-lp-supporting">
                Untuk owner, admin cabang, dan superadmin.
              </p>
            </div>
            <LoginForm />
          </div>
        </main>
      </div>
    </div>
  );
}
