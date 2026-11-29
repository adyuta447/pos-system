import { KeyRound } from "lucide-react";
import { StatusBadge } from "@/components/atoms/StatusBadge";
import { FlowStep } from "@/components/molecules/FlowStep";
import { SectionTitle } from "@/components/molecules/SectionTitle";
import { SUBSCRIPTION_STEPS } from "@/config/landing";
import type { BranchStatus } from "@/data/mock";
import { revealDelay } from "@/lib/reveal";

interface ExampleBranch {
  name: string;
  licenseKey: string;
  status: BranchStatus;
}

// Contoh ilustrasi; format kode sama dengan licenseKey di halaman Cabang & Lisensi.
const EXAMPLE_BRANCHES: ExampleBranch[] = [
  { name: "Cabang Kemang", licenseKey: "POS-KMG-2026-8812", status: "Aktif" },
  { name: "Cabang Tebet", licenseKey: "POS-TBT-2026-4409", status: "Menunggu Aktivasi" },
  { name: "Cabang Depok", licenseKey: "POS-DPK-2026-1307", status: "Nonaktif" },
];

const STATUS_NOTE: Record<BranchStatus, string> = {
  Aktif: "Kasir bisa bertransaksi",
  "Menunggu Aktivasi": "Menunggu konfirmasi pembayaran",
  Nonaktif: "Langganan belum diperpanjang",
};

export function SubscriptionSection() {
  return (
    <section id="langganan" className="scroll-mt-28 bg-white px-4 py-16 md:px-16 md:py-20">
      <SectionTitle tag="Cara Langganan" title="Satu Kode Akses untuk Setiap Cabang">
        Aplikasi kasir hanya bisa dipakai dengan kode akses (license key) yang diaktifkan oleh admin kami setelah
        pembayaran langganan cabang dikonfirmasi.
      </SectionTitle>

      <div className="mx-auto mt-20 grid max-w-[1100px] items-start gap-12 lg:grid-cols-[1fr_1.05fr]">
        <ol>
          {SUBSCRIPTION_STEPS.map((step, i) => (
            <FlowStep key={step.title} step={step} index={i} style={revealDelay(i)} />
          ))}
        </ol>

        <div className="tray reveal lg:sticky lg:top-32" style={revealDelay(2)}>
          <div className="inner-card overflow-hidden">
            <div className="flex items-center gap-2 border-b border-line-subtle px-5 py-3.5">
              <KeyRound className="size-4 text-ink-3" strokeWidth={1.75} aria-hidden />
              <p className="label-mono text-ink-2">Lisensi cabang</p>
            </div>
            <ul>
              {EXAMPLE_BRANCHES.map((b) => (
                <li key={b.licenseKey} className="flex flex-wrap items-center justify-between gap-3 border-b border-line-subtle px-5 py-4 last:border-0">
                  <div className="min-w-0">
                    <p className="text-[14px] font-medium text-ink">{b.name}</p>
                    <p className="mt-0.5 font-mono text-[12.5px] text-ink-3">{b.licenseKey}</p>
                  </div>
                  <div className="flex flex-col items-start gap-1 sm:items-end">
                    <StatusBadge status={b.status} />
                    <span className="text-[12px] text-ink-3">{STATUS_NOTE[b.status]}</span>
                  </div>
                </li>
              ))}
            </ul>
          </div>
          <p className="px-3 py-2.5 text-[12.5px] text-ink-3">
            Pengingat jatuh tempo dikirim H-7 dan H-1 ke owner.
          </p>
        </div>
      </div>
    </section>
  );
}
