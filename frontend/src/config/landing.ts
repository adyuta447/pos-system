import {
  Banknote,
  Building2,
  ChartColumn,
  Clock,
  Package,
  QrCode,
  ShieldCheck,
  type LucideIcon,
} from "lucide-react";

export const LANDING_NAV = [
  { href: "#solusi", label: "Solusi" },
  { href: "#layanan", label: "Layanan" },
  { href: "#fitur", label: "Fitur" },
  { href: "#harga", label: "Harga" },
  { href: "#faq", label: "FAQ" },
] as const;

export const BUSINESS_TYPES = [
  "Warung makan",
  "Toko kelontong",
  "Kedai kopi",
  "Bakery",
  "Minimarket",
  "Laundry",
  "Toko fashion",
  "Apotek",
];

export type Solution = {
  id: string;
  tab: string;
  eyebrow: string;
  title: string;
  body: string;
  points: string[];
};

export const SOLUTIONS: Solution[] = [
  {
    id: "warung",
    tab: "Warung & Toko",
    eyebrow: "Satu cabang",
    title: "Kasir cepat tanpa hitung manual",
    body: "Pilih produk, terima Cash atau QRIS, kembalian dihitung otomatis. Setiap transaksi langsung mengurangi stok.",
    points: ["Pembayaran Cash dan QRIS", "Kembalian otomatis", "Struk cetak atau digital", "Stok berkurang setiap transaksi"],
  },
  {
    id: "cabang",
    tab: "Multi-cabang",
    eyebrow: "2 sampai 5 cabang",
    title: "Semua cabang dalam satu dashboard",
    body: "Owner melihat penjualan seluruh cabang sekaligus, lalu buka satu cabang untuk melihat detailnya. Tidak perlu lagi rekap lewat WhatsApp.",
    points: ["Ringkasan lintas cabang", "Bandingkan performa cabang", "Riwayat transaksi per kasir", "Akun admin per cabang"],
  },
  {
    id: "admin",
    tab: "Admin Cabang",
    eyebrow: "Operasional harian",
    title: "Stok dan laporan cabang selalu rapi",
    body: "Admin cabang mengelola produk, memantau stok yang hampir habis, dan menyiapkan laporan keuangan untuk owner.",
    points: ["Tambah dan edit produk", "Peringatan stok menipis", "Pemasukan dan pengeluaran", "Laporan per periode"],
  },
];

export type Service = { icon: LucideIcon; title: string; body: string };

export const SERVICES: Service[] = [
  {
    icon: Banknote,
    title: "Kasir di tablet",
    body: "Aplikasi kasir untuk transaksi Cash dan QRIS, dengan struk yang bisa dicetak atau dikirim.",
  },
  {
    icon: ChartColumn,
    title: "Dashboard owner",
    body: "Pendapatan, jumlah transaksi, dan metode pembayaran seluruh cabang dalam satu layar.",
  },
  {
    icon: Package,
    title: "Produk dan stok",
    body: "Stok terupdate setiap ada penjualan, jadi selisih antara catatan dan rak bisa ditekan.",
  },
  {
    icon: ShieldCheck,
    title: "Akses sesuai peran",
    body: "Owner, admin cabang, dan kasir masing-masing hanya melihat data yang menjadi tugasnya.",
  },
];

export type Feature = { icon: LucideIcon; eyebrow: string; title: string; body: string; rows: [string, string][] };

export const FEATURES: Feature[] = [
  {
    icon: QrCode,
    eyebrow: "Pembayaran",
    title: "Cash dan QRIS di satu layar",
    body: "Kasir memasukkan uang yang diterima dan kembalian langsung tampil. Untuk QRIS, transaksi baru selesai setelah pembayaran terkonfirmasi.",
    rows: [
      ["Total", "Rp 86.000"],
      ["Diterima", "Rp 100.000"],
      ["Kembalian", "Rp 14.000"],
    ],
  },
  {
    icon: Building2,
    eyebrow: "Lisensi cabang",
    title: "Langganan per cabang yang jelas",
    body: "Setiap cabang punya lisensi sendiri. Owner diingatkan H-7 dan H-1 sebelum jatuh tempo agar kasir tidak berhenti.",
    rows: [
      ["Cabang Kemang", "Aktif"],
      ["Cabang Depok", "Jatuh tempo H-7"],
      ["Cabang Bekasi", "Menunggu aktivasi"],
    ],
  },
  {
    icon: Clock,
    eyebrow: "Absensi",
    title: "Absensi kasir dengan PIN",
    body: "Owner membuat PIN untuk setiap kasir. Jam masuk dan pulang tercatat otomatis dengan waktu yang tepat.",
    rows: [
      ["Andi", "Masuk 08.02"],
      ["Rina", "Masuk 08.15"],
      ["Dodi", "Pulang 16.04"],
    ],
  },
];

export const PRICE_PER_BRANCH = 30_000;

export const PRICING_POINTS = [
  "Aplikasi kasir untuk tablet",
  "Pembayaran Cash dan QRIS",
  "Produk dan stok tanpa batas",
  "Dashboard owner dan admin cabang",
  "Laporan pemasukan dan pengeluaran",
  "Riwayat transaksi dan log aktivitas",
];

export const STEPS = [
  { title: "Daftarkan usaha", body: "Tim kami membuat akun owner untuk usaha Anda." },
  { title: "Atur cabang dan produk", body: "Owner menambah cabang, admin cabang, dan daftar produk beserta stok." },
  { title: "Aktifkan lisensi", body: "Bayar Rp30.000 per cabang, lisensi cabang diaktifkan setelah pembayaran dikonfirmasi." },
  { title: "Mulai transaksi", body: "Kasir login di tablet dan langsung melayani pembeli." },
];

export const FAQS = [
  {
    q: "Usaha seperti apa yang cocok memakai POS UMKM?",
    a: "Usaha kecil sampai menengah yang masih mencatat penjualan secara manual, baik yang punya satu cabang maupun beberapa cabang.",
  },
  {
    q: "Berapa biayanya?",
    a: "Rp30.000 per bulan untuk setiap cabang. Tidak ada paket bertingkat, semua fitur tersedia di setiap cabang.",
  },
  {
    q: "Metode pembayaran apa saja yang didukung kasir?",
    a: "Cash dengan kembalian otomatis dan QRIS. Transaksi QRIS dianggap selesai setelah pembayaran terkonfirmasi.",
  },
  {
    q: "Bisakah saya memantau beberapa cabang sekaligus?",
    a: "Bisa. Owner melihat data gabungan seluruh cabang dan bisa membuka detail per cabang. Admin cabang hanya melihat data cabangnya sendiri.",
  },
  {
    q: "Bagaimana lisensi cabang diaktifkan?",
    a: "Setelah pembayaran dikonfirmasi, tim kami mengaktifkan lisensi cabang. Anda akan diingatkan H-7 dan H-1 sebelum jatuh tempo.",
  },
];
