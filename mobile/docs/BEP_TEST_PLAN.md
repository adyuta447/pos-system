# Rencana Uji Manual — BEP & HPP (aplikasi Kasir)

Acuan: `docs/BEP_SPEC.md`. Semua angka harapan di bawah diambil dari **golden example Nasi Ayam Goreng** di spec.
Kalau hasil di aplikasi beda 1 rupiah saja, catat sebagai **gagal**: pembulatan sudah diatur di spec.

Status: draf. Langkah 3 (UI) dan 4 (Excel) belum dibuat, jadi nama tombol/menu di bawah masih perkiraan dari
spec. Sesuaikan setelah UI jadi, tapi **angka harapan tidak boleh berubah**.

## 0. Cara mencatat hasil

Untuk setiap kasus tulis: ID, Lulus/Gagal, perangkat + versi build, dan foto layar bila gagal.
Uji di minimal: 1 HP Android fisik + web (Chrome). Bila ada printer, uji struk sekali di akhir (bagian 9).

## 1. Data uji (masukkan persis seperti ini)

**Pengaturan toko**
- Tarif PLN: Rp1.444,70/kWh (bawaan; disimpan 144470 sen)
- Hari buka per bulan: 26 (bawaan)

**Bahan habis pakai (consumables)**
| Nama | Jenis | Harga beli | Isian |
|---|---|---|---|
| Minyak goreng | yield | Rp36.000 / jerigen | 150 porsi per unit |
| Gas 3 kg | yield | Rp22.000 / tabung | 5 kali masak × 40 porsi = 200 porsi |
| Rice cooker | appliance | — | 400 W, masak 30 menit, warm 40 W × 240 menit, 20 porsi per masak |

**Produk: Nasi Ayam Goreng**, harga jual Rp20.000
| Komponen | Isian | Harapan Rp/porsi |
|---|---|---|
| Ayam | langsung | 7.000 |
| Nasi | langsung (120 g × Rp14.000/kg) | 1.680 |
| Bumbu | langsung | 800 |
| Kemasan | langsung (box + sendok) | 1.200 |
| Minyak goreng | tautan, bobot 1 | 240 |
| Gas 3 kg | tautan, bobot 1 | 110 |
| Rice cooker | tautan, bobot 1 | 26 |
| **HPP** | | **11.056** |

**Produk kedua: Es Teh**, harga jual Rp5.000, HPP langsung Rp1.500 (untuk uji sales mix).
**Produk ketiga: Kerupuk**, harga jual Rp2.000, **HPP tidak diisi** (untuk uji "HPP belum diatur").

**Biaya Tetap per bulan** (Pengeluaran, jenis Biaya Tetap): Sewa 2.500.000 · Gaji 4.000.000 ·
Listrik sisa PLN 350.000 · Internet 250.000 · Air 300.000 → **total 7.400.000**.

## 2. Pengaturan

| ID | Langkah | Harapan |
|---|---|---|
| ST-01 | Instal baru, buka Pengaturan | Tarif PLN tampil Rp1.444,70; hari buka 26 |
| ST-02 | Ubah tarif ke Rp1.500, simpan, tutup & buka aplikasi lagi | Nilai tetap Rp1.500 |
| ST-03 | Isi hari buka 0, lalu huruf, lalu kosong | Ditolak dengan pesan jelas; aplikasi tidak crash |
| ST-04 | Kembalikan tarif ke Rp1.444,70 | Dipakai untuk semua kasus berikut |

## 3. Bahan habis pakai & listrik alat

| ID | Langkah | Harapan |
|---|---|---|
| CS-01 | Buat Minyak goreng (36.000, 150 porsi) | Tampil biaya per porsi **Rp240** |
| CS-02 | Buat Gas 3 kg dengan bantuan "kali masak × porsi per masak" = 5 × 40 | Porsi per unit terisi **200**; biaya per porsi **Rp110** |
| CS-03 | Buat Rice cooker (400 W, 30 mnt, warm 40 W × 240 mnt, 20 porsi) | Per masak **Rp520**, per porsi **Rp26** (bukan 520/20 dibulatkan dari angka lain) |
| CS-04 | Rice cooker tanpa warm (warm 0) | Per masak Rp289, per porsi Rp14 |
| CS-05 | Isi porsi per unit 0, atau porsi per masak 0 | Ditolak dengan pesan; tidak tersimpan |
| CS-06 | Isi watt / menit minus | Ditolak |
| CS-07 | Pemilik tidak pernah diminta mengetik persen di layar mana pun | Tidak ada isian persen |

## 4. HPP produk

| ID | Langkah | Harapan |
|---|---|---|
| HP-01 | Atur HPP Nasi Ayam Goreng sesuai tabel bagian 1 | HPP **Rp11.056**; MK/porsi **Rp8.944**; rasio **44,72%** |
| HP-02 | Ubah bobot Minyak goreng ke 2 | Komponen minyak jadi Rp480; HPP Rp11.296. Kembalikan ke 1 |
| HP-03 | Lihat daftar produk | Kerupuk bertanda **"HPP belum diatur"**, bukan HPP Rp0 / margin 100% |
| HP-04 | Hapus semua komponen dari produk yang tadinya punya HPP | Kembali bertanda "HPP belum diatur" (lihat Open question di spec) |
| HP-05 | Harga jual Rp11.056 (sama dengan HPP) atau Rp10.000 | BEP unit tidak ditampilkan sebagai angka; ada peringatan "tidak akan balik modal" |

## 5. Pengeluaran (Biaya Variabel / Biaya Tetap)

| ID | Langkah | Harapan |
|---|---|---|
| EX-01 | Tambah pengeluaran tiap kategori bawaan tanpa menyentuh jenis biaya | Jenis biaya terisi otomatis sesuai bawaan kategori (Bahan baku, Kemasan → Biaya Variabel; lainnya: lihat Open question) |
| EX-02 | Ubah jenis biaya satu pengeluaran secara manual, simpan, buka lagi | Pilihan manual tersimpan |
| EX-03 | Catat pembelian Gas 3 kg Rp23.000, ditautkan ke consumable Gas | Harga terakhir Gas jadi Rp23.000; biaya per porsi gas jadi Rp115 |
| EX-04 | Setelah EX-03, buka HPP Nasi Ayam Goreng | Komponen gas Rp115, HPP Rp11.061. **Transaksi lama tidak berubah** (lihat TR-03) |
| EX-05 | Masukkan 5 Biaya Tetap dari bagian 1 di bulan uji | Total Biaya Tetap **Rp7.400.000** |

## 6. Transaksi & snapshot HPP

| ID | Langkah | Harapan |
|---|---|---|
| TR-01 | Jual 1 Nasi Ayam Goreng (HPP 11.056) | Item transaksi menyimpan HPP 11.056 |
| TR-02 | Jual 1 Kerupuk (HPP belum diatur) | Transaksi tetap bisa diproses; HPP item kosong (bukan 0) |
| TR-03 | Ubah HPP Nasi Ayam Goreng (mis. EX-03), lalu buka Riwayat transaksi TR-01 | HPP item TR-01 **tetap 11.056** |
| TR-04 | Batalkan/void transaksi (bila fitur ada) | Tidak ikut dihitung di laporan BEP |

## 7. Laporan BEP & kartu harian

Siapkan bulan uji: Biaya Tetap 7.400.000, terjual 1.200 Nasi Ayam Goreng (HPP 11.056).
Cara cepat: buat transaksi dengan qty 1.200 dalam beberapa transaksi.

| ID | Langkah | Harapan |
|---|---|---|
| LB-01 | Laporan BEP, pilih bulan uji | Penjualan **Rp24.000.000**; Biaya Variabel **Rp13.267.200**; MK **Rp10.732.800**; rasio **44,72%** |
| LB-02 | | BEP rupiah **Rp16.547.406**; laba **Rp3.332.800**; margin keamanan **31,05%** |
| LB-03 | BEP per produk Nasi Ayam Goreng | **828 porsi/bulan**, **32 porsi/hari** |
| LB-04 | Tambah 800 Es Teh (Rp5.000, HPP 1.500) di bulan yang sama | Penjualan 28.000.000; BV 14.467.200; rasio 48,33%; BEP **Rp15.310.948**; laba 6.132.800; margin keamanan 45,32% |
| LB-05 | Ada penjualan Kerupuk (HPP belum diatur) | Kerupuk tampil di daftar dengan "HPP belum diatur" dan **peringatan terlihat** bahwa produk ini tidak ikut total BEP |
| LB-06 | Pilih bulan tanpa transaksi | Tidak crash; rasio/BEP tampil "—" atau pesan, bukan 0% / NaN |
| LB-07 | Bulan dengan penjualan di bawah Biaya Tetap (mis. hanya 100 porsi) | Laba minus tampil dengan tanda minus; margin keamanan minus |
| LB-08 | Kartu "Hari ini: X% menuju BEP harian" di layar Kasir | Angka naik setelah tiap transaksi; tidak error saat belum ada transaksi hari ini |
| LB-09 | Ubah hari buka 26 → 30 | BEP harian ikut berubah (828 / 30 = 28 porsi/hari) |
| LB-10 | Cek Arus Kas vs Laba | Pembelian bahan baku muncul di **Arus Kas**, tidak dihitung dua kali di **Laba** (Laba memakai HPP barang terjual) |

## 8. Estimasi vs aktual (consumable yield)

Siapkan: dalam satu bulan, beli Minyak goreng 10 kali total Rp220.000; porsi terjual berbobot 1.800.

| ID | Langkah | Harapan |
|---|---|---|
| EA-01 | Lihat bagian Biaya Variabel di laporan | Biaya aktual minyak per porsi **Rp122** (estimasi Rp240) |
| EA-02 | | Saran porsi per unit **180** (isian sekarang 150) |
| EA-03 | Consumable tanpa porsi terjual / tanpa pembelian di bulan itu | Tampil "—" atau "belum ada data", bukan 0 atau error |

## 9. Ekspor Excel

Ekspor bulan uji LB-01 lalu buka di Excel **dan** Google Sheets.

| ID | Langkah | Harapan |
|---|---|---|
| XL-01 | Buka file | Ada 6 sheet: **Ringkasan, Per Produk, Pengeluaran, BEP Harian, Biaya Variabel, Cara Hitung**; label Bahasa Indonesia |
| XL-02 | Klik sel MK, rasio, BEP unit, BEP rupiah, margin keamanan | Isinya **rumus**, bukan angka mati. BEP unit memakai `ROUNDUP(...;0)` |
| XL-03 | Bandingkan angka dengan layar Laporan | Sama persis dengan LB-01 s.d. LB-03 (tampilan persen boleh beda format) |
| XL-04 | Ubah harga jual Nasi Ayam Goreng di sheet ke 22.000 | Sel turunan ikut berubah (MK/porsi jadi 10.944; BEP unit jadi 677) |
| XL-05 | Produk tanpa HPP | Tertulis "HPP belum diatur" dan tidak ikut total; ada peringatan |
| XL-06 | Ekspor di web dan di Android | File terunduh/terbagikan, bisa dibuka di kedua platform |

## 10. Pembaruan dari versi lama (migrasi v4 → v5)

Pakai HP yang masih berisi data versi sebelumnya (jangan instal bersih).

| ID | Langkah | Harapan |
|---|---|---|
| MG-01 | Catat jumlah produk, transaksi, pengeluaran sebelum update | — |
| MG-02 | Update aplikasi, buka | Tidak crash; jumlah produk/transaksi/pengeluaran sama dengan MG-01 |
| MG-03 | Lihat produk lama | Semua bertanda "HPP belum diatur" |
| MG-04 | Lihat pengeluaran lama | Semua punya jenis biaya sesuai bawaan kategorinya |
| MG-05 | Lihat transaksi lama di Riwayat dan Laporan BEP | Item lama tanpa HPP diperlakukan sebagai "HPP belum diatur", bukan biaya 0 |
| MG-06 | Pengaturan | Tarif PLN 1.444,70 dan hari buka 26 terisi bawaan |

## 11. Uji otomatis yang sudah ada

- `packages/pos_core/test/bep_test.dart`: rumus murni (golden example, pembulatan, input tidak valid).
  Jalankan: `cd packages/pos_core && dart test test/bep_test.dart`. Hasil terakhir (2026-11-28): **52 lulus**.
- Uji data layer (migrasi v4→v5, snapshot HPP, bawaan costType, estimasi vs aktual) ditambahkan setelah
  langkah 2 di spec selesai.
