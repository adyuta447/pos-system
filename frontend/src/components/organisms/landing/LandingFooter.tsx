import { PillLink } from "@/components/atoms/PillLink";
import { Wordmark } from "@/components/atoms/Wordmark";
import {
  FOOTER_QUICK_LINKS,
  FOOTER_UTILITIES,
  SOCIALS,
} from "@/config/landing";
import "@/app/struk.css";
import Image from "next/image";
import Link from "next/link";

const LEGAL_LINKS = [
  "Kebijakan Privasi",
  "Syarat Layanan",
  "Pengaturan Cookie",
];

export function LandingFooter() {
  return (
    <footer
      id="kontak"
      className="relative overflow-hidden bg-lp-primary-light px-4 py-16 md:px-16 md:py-20"
    >
      <Image
        src="/landing/footer-blur.svg"
        alt=""
        width={1671}
        height={975}
        aria-hidden
        className="pointer-events-none absolute left-1/2 top-[190px] h-auto w-[116%] max-w-none -translate-x-1/2 opacity-70"
      />

      <div className="relative mx-auto flex max-w-[1312px] flex-col gap-16">
        <div className="flex flex-col gap-12 lg:flex-row lg:gap-16">
          <div className="flex flex-1 flex-col gap-8">
            <div className="flex h-14 items-center">
              <Wordmark />
            </div>
            <div className="flex flex-col gap-6 leading-[1.5] text-lp-text">
              <div className="flex flex-col gap-1">
                <p className="text-[16px] font-medium tracking-[-0.01em]">
                  Alamat:
                </p>
                <p className="text-[14px]">Jakarta, Indonesia</p>
              </div>
              <div className="flex flex-col gap-1">
                <p className="text-[16px] font-medium tracking-[-0.01em]">
                  Kontak:
                </p>
                <p className="text-[14px]">(021) 1234 5678</p>
                <p className="text-[14px]">halo@bayarin.id</p>
              </div>
            </div>
            <ul className="flex gap-1">
              {SOCIALS.map((social) => (
                <li key={social.label}>
                  <Link
                    href="#"
                    aria-label={social.label}
                    className="grid size-10 place-items-center rounded-full transition hover:-translate-y-0.5 hover:bg-white"
                  >
                    <Image src={social.icon} alt="" width={24} height={24} />
                  </Link>
                </li>
              ))}
            </ul>
          </div>

          <div className="flex flex-1 gap-8">
            <nav
              aria-label="Tautan cepat"
              className="flex flex-1 flex-col gap-4"
            >
              <p className="text-[16px] font-medium leading-[1.5] tracking-[-0.01em] text-lp-text">
                Tautan Cepat
              </p>
              <ul>
                {FOOTER_QUICK_LINKS.map((link) => (
                  <li key={link.href}>
                    <Link
                      href={link.href}
                      className="block py-2 text-[14px] leading-[1.5] text-lp-supporting transition-colors hover:text-lp-text"
                    >
                      {link.label}
                    </Link>
                  </li>
                ))}
              </ul>
            </nav>
            <div className="flex flex-1 flex-col gap-4">
              <p className="text-[16px] font-medium leading-[1.5] tracking-[-0.01em] text-lp-text">
                Lainnya
              </p>
              <ul>
                {FOOTER_UTILITIES.map((item) => (
                  <li
                    key={item}
                    className="py-2 text-[14px] leading-[1.5] text-lp-supporting"
                  >
                    {item}
                  </li>
                ))}
              </ul>
            </div>
          </div>

          <div className="flex flex-col items-start gap-6 lg:w-[400px]">
            <div className="flex flex-col gap-4 text-[16px] leading-[1.5] tracking-[-0.01em] text-lp-text">
              <p className="font-medium">Terhubung dengan Kami</p>
              <p className="text-lp-supporting">
                Ceritakan kebutuhan usaha Anda, tim kami siap membantu
                mencarikan solusi yang pas.
              </p>
            </div>
            <PillLink href="/login">Jadwalkan Panggilan</PillLink>
          </div>
        </div>

        {/* Ujung struk: barcode dan salam penutup. */}
        <div className="flex flex-col items-center">
          <div
            aria-hidden
            className="lp-barcode w-[min(320px,70vw)] opacity-80"
          />
          <p
            aria-hidden
            className="mt-2 font-mono text-[12px] tracking-[0.3em] text-lp-supporting"
          >
            BAYARIN 2026
          </p>
          <p
            data-split="chars"
            className="mt-8 whitespace-nowrap text-center text-[clamp(2.6rem,13vw,13rem)] font-semibold leading-[0.9] tracking-[-0.05em] text-lp-primary-darkest"
          >
            Terima kasih.
          </p>
        </div>

        <div className="flex flex-col gap-8 border-t border-lp-border pt-8 text-[14px] text-lp-text md:flex-row md:items-start md:justify-between">
          <div className="flex flex-col gap-1 leading-[1.5]">
            <p>© 2026 Bayarin by Arkakode. Hak cipta dilindungi.</p>
            <p className="text-[12.5px] text-lp-supporting">
              Ilustrasi: Open Peeps oleh Pablo Stanley (CC BY 4.0). Kertas struk: “Paper cash receipt template” (Figma Community).
            </p>
          </div>
          <ul className="flex flex-wrap gap-6">
            {LEGAL_LINKS.map((label) => (
              <li key={label} className="underline">
                {label}
              </li>
            ))}
          </ul>
        </div>
      </div>
    </footer>
  );
}
