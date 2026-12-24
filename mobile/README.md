# Aplikasi kasir (mobile)

## Peringatan rilis

Backend belum mendukung diskon pesanan. Buat dan deploy dulu dukungan itu (termasuk migrasi baru, rencananya
`backend/migrations/0005_transaction_discount.sql`) sebelum tablet melakukan sync di produksi. Backend lama
mengabaikan diskon, tetapi tablet tetap menandai transaksinya sudah terkirim. Server tidak akan pernah menerima
diskon itu kecuali di-backfill, sehingga BEP dan keuangan di web tercatat lebih besar dari sebenarnya.

## Menjalankan dengan server

App kasir meminta license key saat pertama dipasang dan memverifikasinya ke backend, jadi backend harus
hidup lebih dulu. Alamat backend diisi saat build lewat `API_BASE_URL`; tanpa itu aktivasi dan Sync gagal
dengan pesan "Alamat server belum diatur di aplikasi ini."

### 1. Backend dan data uji

Dari root repo:

```sh
docker compose up -d --build postgres api frontend   # web 3000, API 8080, Postgres 5433
cd backend
APP_ENV=development go run ./cmd/seed       # seed menolak jalan tanpa APP_ENV=development
```

Di PowerShell: `$env:APP_ENV = "development"; go run ./cmd/seed`.

Database yang sudah ada tidak menjalankan migrasi baru sendiri. Jalankan file di `backend/migrations` yang
belum pernah dijalankan, berurutan dan masing-masing sekali, misalnya:

```sh
docker exec -i pos-postgres psql -U pos -d pos_umkm < backend/migrations/0004_expense_qty.sql
```

PowerShell tidak mendukung `<`, jadi jalankan lewat `cmd`:

```powershell
cmd /c "docker exec -i pos-postgres psql -U pos -d pos_umkm < backend\migrations\0004_expense_qty.sql"
```

### 2. App

Dari `mobile/apps/kasir`:

```sh
# Emulator Android (10.0.2.2 = komputer host)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

# Perangkat fisik: pakai IP LAN komputer yang menjalankan backend
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080
```

HTTP polos (`http://`) hanya untuk build debug. Build release dan profile menolak alamat `http://` sebelum
mengirim apa pun, jadi butuh server `https://`. Untuk APK release, dari folder `mobile/`:

```sh
make apk API_BASE_URL=https://alamat-server
make install
```

`make apk` berhenti dengan pesan galat bila `API_BASE_URL` kosong atau tidak diawali `https://`.
`make install` hanya memasang APK hasil `make apk` terakhir.

Jangan pakai `flutter run` di tablet yang sudah berisi data: app bisa ter-uninstall.

### 3. License key uji

Buka web di http://localhost:3000, login sebagai `owner@warung.id` (password `secret123`), buka menu
**Cabang & Lisensi**, lalu salin kunci lisensi **Cabang Sudirman**. Masukkan di layar **Aktivasi lisensi**,
tekan **Verifikasi**, lalu **Lanjut ke setup**.

Key dari seeder berlaku 30 hari sejak seed pertama, walau log seeder menyebut 90 hari. Menjalankan seed lagi
tidak memperpanjangnya. Bila sudah habis, terbitkan key baru:

1. Sebagai owner, di **Cabang & Lisensi** tekan **Bayar Langganan** pada Cabang Sudirman dan unggah bukti.
2. Sebagai superadmin (`admin@posumkm.id`), buka **Pembayaran Langganan** lalu **Konfirmasi**.
3. Sebagai owner, salin key baru dari **Cabang & Lisensi**.

### 4. Sync

Di tablet, ketuk foto profil (di HP: **Lainnya**, lalu baris profil berlabel **Pengaturan**). Di halaman
**Settings**, buka tab **Sync** dan tekan **Sync sekarang**. Sync hanya manual.

Perhatian: tablet mengirim daftar produk lengkap. Produk cabang di server yang tidak ada di tablet ditandai
terhapus, termasuk produk dari seeder. Tablet yang belum punya produk sama sekali tidak mengirim daftar produk.
