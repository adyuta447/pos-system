"use client";

import { Lock } from "lucide-react";
import Link from "next/link";
import { buttonClass } from "@/components/atoms/Button";
import { Modal } from "@/components/molecules/Modal";
import { DEMO_BLOCKED } from "@/lib/api/demo";
import { closeDemoNotice, useDemoNotice } from "@/lib/demoNotice";

/** Pop-up saat pengunjung demo menekan fitur yang dikunci. */
export function DemoNoticeDialog() {
  if (!useDemoNotice()) return null;
  return (
    <Modal title="Mode Demo" onClose={closeDemoNotice}>
      <div className="flex flex-col items-center gap-4 py-2 text-center">
        <span className="grid size-10 place-items-center rounded-full bg-tray text-ink">
          <Lock className="size-4" aria-hidden />
        </span>
        <p className="text-[14px] leading-[1.5] text-ink-2">{DEMO_BLOCKED}</p>
        <div className="flex w-full flex-col gap-2 sm:flex-row">
          <button type="button" onClick={closeDemoNotice} className={buttonClass({ variant: "outline" }, "flex-1")}>
            Eksplor Fitur Lain
          </button>
          {/* _top: dashboard demo bisa berada di dalam iframe halaman /demo. */}
          <Link href="/#harga" target="_top" className={buttonClass({ variant: "dark" }, "flex-1")}>
            Lihat Paket
          </Link>
        </div>
      </div>
    </Modal>
  );
}
