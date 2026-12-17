import Image from "next/image";
import { SectionTitle } from "@/components/molecules/SectionTitle";
import { revealDelay } from "@/lib/reveal";

const CARD =
  "reveal overflow-hidden rounded-[32px] transition-transform duration-300 hover:-translate-y-1";

export function ServicesSection() {
  return (
    <section
      id="layanan"
      className="scroll-mt-28 bg-white px-4 py-16 md:px-16 md:py-20"
    >
      <SectionTitle title="Satu Data untuk Kasir, Admin, dan Owner">
        Transaksi di meja kasir langsung tercatat, dipakai admin cabang untuk
        stok dan laporan, lalu dibaca owner di dashboard.
      </SectionTitle>

      <div className="mx-auto mt-20 grid max-w-[1312px] gap-4 lg:grid-cols-2">
        <div className="flex flex-col gap-4">
          <article
            className={`${CARD} flex min-h-[370px] flex-col bg-lp-secondary sm:flex-row`}
          >
            <div className="flex flex-col justify-center gap-6 p-6 text-white sm:w-[328px] sm:shrink-0">
              <h3 className="text-[32px] font-semibold tracking-[-0.01em] lg:text-[40px]">
                Transaksi Tunai &amp; QRIS
              </h3>
              <p className="text-[16px] leading-[1.5] tracking-[-0.01em] text-white/80">
                Setiap struk dari kasir tercatat lengkap dengan cabang, item,
                metode bayar, dan statusnya.
              </p>
            </div>
            <div className="relative m-4 ml-0 h-[338px] flex-1 overflow-hidden rounded-[20px] max-sm:ml-4">
              <Image
                unoptimized
                src="/landing/shot-transactions-table.webp"
                alt=""
                fill
                sizes="320px"
                className="object-cover object-left-top"
              />
            </div>
          </article>

          <article
            style={revealDelay(1)}
            className={`${CARD} flex flex-col gap-6 bg-lp-grey p-6`}
          >
            <Image
              unoptimized
              src="/landing/shot-products-table.webp"
              alt=""
              width={1200}
              height={300}
              className="h-auto w-full rounded-2xl border border-line-subtle"
            />
            <div className="flex flex-col gap-2">
              <h3 className="text-[24px] font-semibold tracking-[-0.01em] text-lp-text">
                Produk &amp; Stok
              </h3>
              <p className="text-[16px] leading-[1.5] tracking-[-0.01em] text-lp-supporting">
                Kelola produk, harga, dan stok. Produk yang menipis langsung
                ditandai.
              </p>
            </div>
          </article>
        </div>

        <article
          style={revealDelay(2)}
          className={`${CARD} flex flex-col bg-lp-primary-dark`}
        >
          <div className="flex flex-col gap-6 p-8 text-white md:p-12">
            <h3 className="text-[32px] font-semibold tracking-[-0.01em] lg:text-[40px]">
              Laporan Keuangan Lintas Cabang
            </h3>
            <p className="text-[16px] leading-[1.5] tracking-[-0.01em] text-white/80">
              Pemasukan, pengeluaran, selisih bersih, dan sisa tunai di laci
              untuk setiap cabang, dalam satu laporan yang bisa diekspor.
            </p>
          </div>
          <Image
            unoptimized
            src="/landing/shot-reports-summary.webp"
            alt=""
            width={1296}
            height={720}
            className="mx-6 mb-6 mt-auto h-auto w-[calc(100%-48px)] rounded-[20px] md:mx-12 md:mb-12 md:w-[calc(100%-96px)]"
          />
        </article>
      </div>
    </section>
  );
}
