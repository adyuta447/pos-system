# Landing `/`: catatan desain

Layout mengikuti Figma Imapos (komponen di `src/components/organisms/landing/`). Font Geist dan Geist Mono, aset di `public/landing/`.

## Konsep: "Struk"

Setiap penjualan jadi struk, setiap struk jadi laporan.
- Hero: barista (kiri) dan printer kasir (kanan) mengapit judul. Struk tercetak saat halaman dibuka; saat discroll ia dicap LUNAS lalu meluncur masuk ke baris INV-261127-0018 di screenshot dashboard, dan baris itu tersorot.
- Detail struk di tempat lain: garis sobek bertakik di kartu harga, barcode + "Terima kasih." di footer, 404 berupa struk "DIBATALKAN".

## Warna

Diambil dari token semantik dashboard (`globals.css`, blok `--lp-*`), dicampur netral hangat dashboard:
- Hijau (success): `--lp-primary` #18794D, turunan #146140, #0F4F34, #0C3A27, latar mint #EEF5EF.
- Amber (warning): `--lp-secondary` #7A5205, #634304, latar #FCF3E2.
- Netral: ink #111110, ink-2 #55544F, line #E0DFDB.
- Ikon Figma asli (cokelat #A27B5C, hijau #00D47C) dan blur latar mint/peach dibiarkan berwarna.

## Motion (GSAP + Lenis, satu ticker)

`LandingMotion.tsx` (dipakai landing dan demo), `src/engine/scroll.ts`:
- Lenis digerakkan `gsap.ticker`; ScrollTrigger membaca Lenis.
- Intro hero: judul per kata dari balik masker (SplitText), label/teks/tombol berurutan, frame dashboard naik dengan tilt 3D.
- Judul section per baris (SplitText), blok `.reveal` naik dari buram ke tajam.
- Kartu fitur: tumpukan sticky, kartu yang tertimpa mengecil dan meredup.
- Marquee logo mengikuti kecepatan scroll; tombol CTA hero magnetis.
- Idle: struk bergoyang, jam struk berdetak, lampu printer berkedip.
- Reduced motion: tanpa Lenis dan tanpa animasi, semua konten terlihat.

## Badge

Sengaja sedikit: hanya tag hero, "Paling Populer", dan "-20%". Tag di atas judul section dan di kartu fitur dihapus.

## Ilustrasi

- `public/landing/peeps/peep-*.svg`: Open Peeps (Pablo Stanley, CC BY 4.0, atribusi wajib, sudah ada di footer). Disusun dari body + head + face di file Figma Community "open peeps", diekspor SVG tanpa latar.
- `public/landing/receipt/`: tekstur dan gerigi kertas dari "Paper cash receipt template" (Figma Community).
