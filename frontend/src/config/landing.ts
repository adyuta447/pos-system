// Isi landing page Bayarin. Tata letak dari Figma, isi mengikuti fitur yang ada di PRD dan dashboard.

export const PRODUCT_NAME = "BAYARIN";

// shortcut: domain produksi diasumsikan dari halo@bayarin.id, ganti bila domain final berbeda.
export const SITE_URL = "https://bayarin.id";

// Pakai "/#..." supaya tautan tetap jalan dari halaman lain (mis. /login).
export const LANDING_NAV = [
  { href: "/#solusi", label: "Solusi" },
  { href: "/#layanan", label: "Layanan" },
  { href: "/#fitur", label: "Fitur" },
  { href: "/#harga", label: "Harga" },
  { href: "/#langganan", label: "Langganan" },
  { href: "/#testimoni", label: "Testimoni" },
  { href: "/#faq", label: "FAQ" },
  { href: "/demo", label: "Demo" },
] as const;

/** Struk contoh di hero. Nomor dan isinya sama dengan baris pertama "Transaksi Terbaru" di hero-dashboard.webp. */
// Toko dan alamat fiktif (data demo), dicetak seperti struk printer thermal 58 mm.
export const HERO_STRUK = {
  store: "Kopi Laris Nusantara",
  branch: "Cabang Kemang",
  address: ["Jl. Kemang Raya No. 12A", "Jakarta Selatan 12730"],
  cashierName: "Rina",
  number: "INV-261127-0018",
  date: "27-11-2026",
  cashier: "Tablet 01",
  order: "Online",
  items: [
    { name: "Kopi Susu Gula Aren", qty: 6, price: 42_000 },
    { name: "Croissant", qty: 4, price: 45_000 },
  ],
  method: "QRIS",
};

export interface ClientLogo {
  src: string;
  width: number;
}

export interface Solution {
  tab: string;
  eyebrow: string;
  title: string;
  body: string;
  points: string[];
}

export interface Feature {
  tag: string;
  title: string;
  body: string;
  image: string;
  /** Kelas latar kartu (token lp-*). */
  background: string;
}

export interface Testimonial {
  logo: ClientLogo;
  quote: string;
  name: string;
  role: string;
  photo: string;
}

export interface Faq {
  question: string;
  answer: string;
}

export interface Social {
  icon: string;
  label: string;
}

export const CLIENT_LOGOS: ClientLogo[] = [
  { src: "/landing/logo-0.svg", width: 164 },
  { src: "/landing/logo-6.svg", width: 167 },
  { src: "/landing/logo-1.svg", width: 161 },
  { src: "/landing/logo-2.svg", width: 173 },
  { src: "/landing/logo-3.svg", width: 155 },
  { src: "/landing/logo-4.svg", width: 179 },
  { src: "/landing/logo-5.svg", width: 140 },
  { src: "/landing/logo-51.svg", width: 122 },
];

export const SOLUTIONS: Solution[] = [
  {
    tab: "Warung & Toko",
    eyebrow: "Untuk usaha satu cabang",
    title: "Kasir Cepat Tanpa Hitung Manual",
    body: "Pilih produk di tablet, terima Tunai atau QRIS, dan kembalian dihitung otomatis. Setiap penjualan langsung mengurangi stok.",
    points: [
      "Pembayaran Tunai dan QRIS",
      "Kembalian dihitung otomatis",
      "Struk cetak atau digital",
      "Stok berkurang setiap transaksi",
    ],
  },
  {
    tab: "Kedai & Kuliner",
    eyebrow: "Untuk usaha makanan dan minuman",
    title: "Catat Penjualan dan Biaya Bahan dengan Rapi",
    body: "Kelompokkan produk per kategori, catat pengeluaran bahan baku, dan lihat selisih bersih harian tanpa rekap manual di buku.",
    points: [
      "Kategori produk (minuman, makanan, dll.)",
      "Pencatatan pengeluaran bahan baku",
      "Pesanan reguler dan online",
      "Laporan selisih bersih harian",
    ],
  },
  {
    tab: "Usaha Multi-Cabang",
    eyebrow: "Untuk owner dengan beberapa cabang",
    title: "Semua Cabang dalam Satu Dashboard",
    body: "Owner melihat penjualan seluruh cabang sekaligus, lalu membuka satu cabang untuk detailnya. Tidak perlu lagi rekap lewat WhatsApp.",
    points: [
      "Ringkasan lintas cabang",
      "Rekap keuangan per cabang",
      "Riwayat transaksi per kasir",
      "Ekspor laporan ke CSV",
    ],
  },
  {
    tab: "Admin Cabang",
    eyebrow: "Untuk operasional harian cabang",
    title: "Stok dan Laporan Cabang Selalu Rapi",
    body: "Admin cabang mengelola produk, memantau stok yang hampir habis, dan mencatat pemasukan di luar kasir untuk dilaporkan ke owner.",
    points: [
      "Tambah dan ubah produk",
      "Peringatan stok menipis",
      "Pemasukan di luar kasir",
      "Akses hanya ke data cabangnya",
    ],
  },
];

export const FEATURES: Feature[] = [
  {
    tag: "Riwayat transaksi",
    title: "Setiap Transaksi Tercatat Rapi",
    body: "Semua struk dari kasir masuk ke dashboard: nomor struk, cabang, item, metode Tunai atau QRIS, dan statusnya. Cari, filter per cabang, lalu ekspor ke CSV.",
    image: "/landing/shot-transactions.webp",
    background: "bg-lp-primary-dark",
  },
  {
    tag: "Laporan keuangan",
    title: "Pemasukan dan Pengeluaran per Cabang",
    body: "Lihat pemasukan bersih, pengeluaran, selisih bersih, dan sisa tunai di laci untuk setiap periode, lengkap dengan rekap per cabang.",
    image: "/landing/shot-reports.webp",
    background: "bg-lp-primary-darker",
  },
  {
    tag: "Produk dan stok",
    title: "Stok Berkurang Otomatis Setiap Penjualan",
    body: "Kelola daftar produk, harga, dan kategori. Stok berkurang setiap ada transaksi, dan produk yang menipis ditandai supaya tidak kehabisan.",
    image: "/landing/shot-products.webp",
    background: "bg-lp-primary-darkest",
  },
  {
    tag: "Kas di luar kasir",
    title: "Catat Pemasukan Lain dan Biaya Harian",
    body: "Pesanan katering, konsinyasi, atau biaya bahan baku dicatat dengan kategori dan sumber kas (laci atau non-tunai), sehingga laporan keuangan tetap lengkap.",
    image: "/landing/shot-incomes.webp",
    background: "bg-lp-secondary-dark",
  },
  {
    tag: "Cabang dan lisensi",
    title: "Kelola Cabang dan Kode Akses Kasir",
    body: "Setiap cabang punya admin dan kode akses (license key) sendiri. Status lisensi, masa aktif, dan cabang yang menunggu aktivasi terlihat dalam satu tabel.",
    image: "/landing/shot-branches.webp",
    background: "bg-lp-secondary",
  },
];

export type PlanVariant = "light" | "popular" | "plain";

export interface Plan {
  name: string;
  monthlyPrice: number;
  tagline: string;
  points: string[];
  cta: string;
  variant: PlanVariant;
}

/** Diskon paket tahunan sesuai label "-20%" di Figma. */
export const YEARLY_DISCOUNT = 0.2;

// shortcut: harga Rupiah sementara (Starter = Rp30.000/cabang dari PRD), tunggu keputusan harga final.
export const PLANS: Plan[] = [
  {
    name: "Starter",
    monthlyPrice: 30_000,
    tagline: "Untuk warung dan usaha satu cabang",
    points: [
      "Aplikasi kasir untuk tablet",
      "Pembayaran Tunai dan QRIS",
      "Struk cetak atau digital",
      "Produk dan stok otomatis",
      "Riwayat transaksi harian",
      "1 cabang dan 1 admin cabang",
    ],
    cta: "Coba Gratis",
    variant: "light",
  },
  {
    name: "Growth",
    monthlyPrice: 75_000,
    tagline: "Untuk usaha yang mulai buka beberapa cabang",
    points: [
      "Semua fitur Starter",
      "Hingga 3 cabang",
      "Dashboard owner lintas cabang",
      "Pemasukan di luar kasir dan pengeluaran",
      "Laporan keuangan per cabang",
      "Ekspor laporan ke CSV",
    ],
    cta: "Coba Gratis",
    variant: "popular",
  },
  {
    name: "Enterprise",
    monthlyPrice: 150_000,
    tagline: "Untuk usaha dengan banyak cabang",
    points: [
      "Semua fitur Growth",
      "Cabang tanpa batas",
      "Admin cabang tanpa batas",
      "Log aktivitas seluruh akun",
      "Pengingat lisensi H-7 dan H-1",
      "Pendampingan onboarding",
    ],
    cta: "Hubungi Sales",
    variant: "plain",
  },
];

// shortcut: testimoni dan logo masih contoh dari template, ganti dengan pelanggan asli sebelum rilis.
export const TESTIMONIALS: Testimonial[] = [
  {
    logo: { src: "/landing/testi-logo-1.svg", width: 167 },
    quote:
      "“Dulu kami merekap penjualan manual setiap malam. Sekarang semua struk tercatat otomatis dan saya bisa melihat pendapatan harian kapan saja.”",
    name: "Arif Santoso",
    role: "Pemilik, Kedai Kopi",
    photo: "/landing/testi-1.webp",
  },
  {
    logo: { src: "/landing/testi-logo-2.svg", width: 140 },
    quote:
      "“Kasir tidak perlu lagi menghitung kembalian di kepala. Antrean lebih cepat dan salah hitung hampir tidak ada.”",
    name: "Melissa Tan",
    role: "Admin Cabang, Rumah Makan",
    photo: "/landing/testi-2.webp",
  },
  {
    logo: { src: "/landing/testi-logo-3.svg", width: 161 },
    quote:
      "“Dengan tiga cabang, saya cukup buka dashboard untuk membandingkan penjualan. Tidak perlu lagi menunggu laporan lewat WhatsApp.”",
    name: "Daniel Wijaya",
    role: "Owner, 3 Cabang",
    photo: "/landing/testi-3.webp",
  },
  {
    logo: { src: "/landing/testi-logo-4.svg", width: 179 },
    quote:
      "“Stok yang menipis langsung ditandai, jadi saya bisa belanja bahan sebelum kehabisan.”",
    name: "Sarah Lim",
    role: "Admin Cabang, Toko Kue",
    photo: "/landing/testi-4.webp",
  },
  {
    logo: { src: "/landing/testi-logo-5.svg", width: 155 },
    quote:
      "“Pemasukan katering dan pengeluaran bahan sekarang tercatat di tempat yang sama dengan penjualan kasir. Laporan bulanan jadi rapi.”",
    name: "Raka Pratama",
    role: "Owner, Usaha Katering",
    photo: "/landing/testi-5.webp",
  },
];

export const FAQS: Faq[] = [
  {
    question: "Usaha apa saja yang bisa memakai Bayarin?",
    answer:
      "UMKM yang masih mencatat penjualan secara manual, seperti warung, toko, kedai, dan usaha kuliner, baik yang punya satu cabang maupun beberapa cabang.",
  },
  {
    question: "Metode pembayaran apa yang didukung kasir?",
    answer:
      "Tunai dengan kembalian otomatis, dan QRIS. Transaksi QRIS dianggap selesai setelah pembayarannya terkonfirmasi.",
  },
  {
    question: "Bisakah saya memantau beberapa cabang sekaligus?",
    answer:
      "Bisa. Owner melihat data gabungan seluruh cabang dan bisa membuka detail per cabang. Admin cabang hanya melihat data cabangnya sendiri.",
  },
  {
    question: "Apa itu kode akses (license key)?",
    answer:
      "Kode unik per cabang yang dipakai untuk membuka aplikasi kasir. Kode ini aktif setelah pembayaran langganan cabang dikonfirmasi oleh admin kami.",
  },
  {
    question: "Apa yang terjadi jika langganan tidak diperpanjang?",
    answer:
      "Anda diingatkan H-7 dan H-1 sebelum jatuh tempo. Jika tidak diperpanjang, kode akses cabang dinonaktifkan sampai pembayaran berikutnya dikonfirmasi.",
  },
];

export const FOOTER_QUICK_LINKS = LANDING_NAV;
export const FOOTER_UTILITIES = [
  "Panduan Pengguna",
  "Status Layanan",
  "Catatan Rilis",
];
export const SOCIALS: Social[] = [
  { icon: "/landing/icon-facebook.svg", label: "Facebook" },
  { icon: "/landing/icon-instagram.svg", label: "Instagram" },
  { icon: "/landing/icon-x.svg", label: "X" },
  { icon: "/landing/icon-linkedin.svg", label: "LinkedIn" },
  { icon: "/landing/icon-youtube.svg", label: "YouTube" },
];

export interface SubscriptionStep {
  title: string;
  body: string;
  illustration: string;
  alt: string;
}

/** Alur langganan: lisensi (kode akses) per cabang yang diaktifkan superadmin, lihat halaman Cabang & Lisensi. */
export const SUBSCRIPTION_STEPS: SubscriptionStep[] = [
  {
    title: "Pilih paket dan daftar",
    body: "Owner memilih paket dan jumlah cabang. Tim kami membuat akun owner, lalu owner menambahkan cabang di dashboard.",
    illustration: "/landing/peeps/peep-signup.svg",
    alt: "Ilustrasi owner mendaftar akun",
  },
  {
    title: "Bayar langganan per cabang",
    body: "Setiap cabang punya langganan sendiri. Setelah dibayar, cabang berstatus Menunggu Aktivasi.",
    illustration: "/landing/peeps/peep-payment.svg",
    alt: "Ilustrasi membayar langganan lewat ponsel",
  },
  {
    title: "Superadmin mengaktifkan lisensi",
    body: "Begitu pembayaran dikonfirmasi, superadmin mengaktifkan cabang dan kode akses (license key) cabang itu terbit.",
    illustration: "/landing/peeps/peep-approve.svg",
    alt: "Ilustrasi admin menyetujui aktivasi cabang",
  },
  {
    title: "Masukkan kode akses di aplikasi kasir",
    body: "Admin cabang memasukkan kode akses di tablet kasir. Hanya cabang dengan kode akses aktif yang bisa memproses transaksi.",
    illustration: "/landing/peeps/peep-tablet.svg",
    alt: "Ilustrasi memasukkan kode akses di tablet kasir",
  },
  {
    title: "Perpanjang sebelum jatuh tempo",
    body: "Owner diingatkan H-7 dan H-1. Jika tidak diperpanjang, kode akses dinonaktifkan sampai pembayaran berikutnya dikonfirmasi.",
    illustration: "/landing/peeps/peep-calendar.svg",
    alt: "Ilustrasi menandai tanggal jatuh tempo di kalender",
  },
];
