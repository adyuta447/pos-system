"use client";

import { pillClass } from "@/components/atoms/PillLink";
import { TabletFrame } from "@/components/atoms/TabletFrame";
import { SectionTitle } from "@/components/molecules/SectionTitle";
import { useDisclosure } from "@/hooks/useDisclosure";
import { useMediaQuery } from "@/hooks/useMediaQuery";

const KASIR_URL = "/demo-kasir/index.html";

export function DemoKasirSection() {
  const app = useDisclosure();
  // Bingkai iPad di layar HP terlalu kecil untuk diketuk; buka aplikasinya layar penuh.
  const embedded = useMediaQuery("(min-width: 768px)");

  return (
    <section className="flex flex-col items-center gap-10 bg-gradient-to-b from-transparent to-tray px-4 py-16 md:px-16 md:py-20">
      <SectionTitle title="Kasir di iPad, langsung dari browser">
        Lihat menu, riwayat transaksi, dan pengeluaran dari data contoh sebulan.
        Pembayaran, perubahan produk, dan laporan BEP terkunci di mode demo.
      </SectionTitle>

      {embedded ? (
        <div className="reveal w-full max-w-[1024px]">
          <TabletFrame>
            {app.isOpen ? (
              <iframe
                src={KASIR_URL}
                title="Demo aplikasi kasir Bayarin"
                className="size-full"
              />
            ) : (
              // Flutter Web beberapa MB, jadi baru diunduh saat pengunjung memintanya.
              <div className="grid size-full place-items-center p-6 text-center">
                <div className="flex flex-col items-center gap-4">
                  <p className="max-w-[360px] text-[16px] leading-[1.5] text-lp-supporting">
                    Aplikasi kasir berjalan langsung di browser, tanpa
                    instalasi.
                  </p>
                  <button
                    type="button"
                    onClick={app.open}
                    className={pillClass()}
                  >
                    Buka Aplikasi Kasir
                  </button>
                </div>
              </div>
            )}
          </TabletFrame>
        </div>
      ) : (
        <div className="reveal flex flex-col items-center gap-3 text-center">
          {/* <a> sengaja: build Flutter web statis di luar routing Next, Link akan berakhir di 404 client-side. */}
          <a href={KASIR_URL} className={pillClass()}>
            Buka Aplikasi Kasir
          </a>
          <p className="text-[14px] text-lp-supporting">
            Paling nyaman dalam posisi layar mendatar.
          </p>
        </div>
      )}
    </section>
  );
}
