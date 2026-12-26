# API Contract — POS UMKM Indonesia (`/api/v1`)

Dokumen ini menjadi acuan resmi antara **Backend (Go/Gin)** dan **Frontend (Next.js)** untuk seluruh endpoint aplikasi web.

## Global Rules & Envelope

Mengacu pada [API-CONTRACT-REF.md](./API-CONTRACT-REF.md):
- **Base URL:** `http://localhost:8080/api/v1` (kecuali `/health`).
- **Response Envelope:** Seluruh response menggunakan format:
  ```json
  {
    "message": "Human-readable message",
    "data": {},
    "status": 200
  }
  ```
- **HTTP Status Header == `status` di Body:** Jangan pernah mengembalikan HTTP `200` dengan body error.
- **`data` selalu ada:** Berisi payload saat sukses, `null` saat error (termasuk `422`: detail validasi ada di `errors` level atas, bukan di `data`).
- **`meta` & `links`:** Hanya ada pada endpoint list yang menggunakan pagination. List kosong tetap mengembalikan `200` dengan `"data": []`.
- **Naming & Tipe Data:** Konsisten `snake_case`. Tanggal menggunakan ISO 8601 (`YYYY-MM-DD` atau `RFC3339`). Nominal uang menggunakan `integer` (Rupiah).
- **Auth Header:** `Authorization: Bearer <access_token>` untuk seluruh endpoint terproteksi.

### Standard Error Responses
- `400`: `{"message": "Bad request", "data": null, "status": 400}`
- `401`: `{"message": "Unauthenticated", "data": null, "status": 401}`
- `403`: `{"message": "You do not have permission to perform this action", "data": null, "status": 403}`
- `404`: `{"message": "Resource not found", "data": null, "status": 404}`
- `409`: `{"message": "Resource already exists", "data": null, "status": 409}`
- `413`: `{"message": "Payload too large", "data": null, "status": 413, "code": "PAYLOAD_TOO_LARGE"}` (hanya `POST /api/v1/sync`: body lebih dari 5 MB)
- `422`: `{"message": "Validation failed", "data": null, "status": 422, "errors": {"field": ["reason"]}}`
- `500`: `{"message": "Internal server error", "data": null, "status": 500}`

---

## 1. Health

### `GET /health`
- **Auth:** Public
- **200 OK:**
  ```json
  {
    "message": "Service healthy",
    "data": { "status": "ok" },
    "status": 200
  }
  ```

---

## 2. Auth (`/api/v1/auth`)

### `POST /api/v1/auth/login`
- **Auth:** Public
- **Request:**
  ```json
  { "email": "owner@warung.id", "password": "secret123" }
  ```
- **200 OK:**
  ```json
  {
    "message": "Login successful",
    "data": {
      "access_token": "<jwt>",
      "token_type": "Bearer",
      "user": {
        "id": "01900000-0000-7000-8000-000000000002",
        "umkm_id": null,
        "branch_id": null,
        "name": "Budi Owner",
        "email": "owner@warung.id",
        "role": "owner",
        "is_active": true
      }
    },
    "status": 200
  }
  ```
- **Catatan `umkm_id`:** Owner bisa memiliki banyak UMKM, sehingga `umkm_id` selalu `null` untuk `owner` (daftar UMKM-nya diambil lewat `GET /api/v1/umkms`). Untuk `branch_admin`, `umkm_id` berisi UMKM cabangnya. `superadmin` → `null`.
- **Errors:** `401` (kredensial salah), `403` (akun/UMKM/cabang nonaktif), `422` (validasi gagal). Owner hanya dicek status akunnya (`is_active`); UMKM owner yang nonaktif tidak memblokir login.

### `POST /api/v1/auth/refresh`
- **Auth:** Bearer (`superadmin`, `owner`, `branch_admin`)
- **200 OK:**
  ```json
  {
    "message": "Token refreshed",
    "data": { "access_token": "<jwt>", "token_type": "Bearer" },
    "status": 200
  }
  ```

### `POST /api/v1/auth/change-password`
- **Auth:** Bearer
- **Request:**
  ```json
  { "old_password": "secret123", "new_password": "newpass123" }
  ```
- **200 OK:**
  ```json
  { "message": "Password updated", "data": null, "status": 200 }
  ```

### `GET /api/v1/auth/me`
- **Auth:** Bearer
- **200 OK:**
  ```json
  {
    "message": "Profile retrieved",
    "data": {
      "id": "01900000-0000-7000-8000-000000000002",
      "umkm_id": null,
      "branch_id": null,
      "name": "Budi Owner",
      "email": "owner@warung.id",
      "role": "owner",
      "is_active": true
    },
    "status": 200
  }
  ```
- Aturan `umkm_id` sama dengan login: `null` untuk `owner`, UMKM cabangnya untuk `branch_admin`.

---

## 3. UMKM & Cabang

**Model kepemilikan:** Superadmin hanya mendaftarkan akun owner. Owner membuat dan mengelola UMKM-nya sendiri, dan satu owner bisa memiliki banyak UMKM (`umkms.owner_id`). Setiap cabang milik tepat satu UMKM.

**Aturan akses (404 kepemilikan):**
- UMKM, cabang, atau data turunannya (staf, settings, langganan, lisensi, transaksi, notifikasi) yang bukan milik pemanggil → `404` (bukan `403`), agar keberadaan data tenant lain tidak bocor. Berlaku untuk `:id` di path, `umkm_id` di body, maupun query `?umkm_id=`.
- Owner hanya mengakses UMKM yang `owner_id`-nya miliknya; `branch_admin` hanya cabang miliknya (`branch_id` dari JWT).
- UMKM yang dinonaktifkan superadmin hilang dari akses owner: tidak muncul di `GET /api/v1/umkms` maupun list gabungan, dan `/branches/:id/*` atau `?umkm_id=` ke UMKM tersebut → `404`.
- Endpoint list owner (`GET /branches`, `/transactions`, `/reports/summary`, `/attendances`, `/notifications`) menerima query **`umkm_id` opsional**: tanpa query → data gabungan semua UMKM milik owner; dengan query → hanya UMKM tersebut (harus milik owner, selain itu `404`). Owner tanpa UMKM → `200` dengan list kosong. Untuk `branch_admin`, query `umkm_id` diabaikan.

### 3.1 Superadmin (`/api/v1/admin/owners`, `/api/v1/admin/umkms`)

#### `POST /api/v1/admin/owners`
- **Auth:** Bearer (`superadmin`)
- **Request:** (`password` minimal 6 karakter)
  ```json
  { "name": "Budi Santoso", "email": "budi@warungmaju.id", "password": "secret123" }
  ```
- **201 Created:**
  ```json
  {
    "message": "Owner created",
    "data": {
      "id": "01900000-0000-7000-8000-000000000002",
      "name": "Budi Santoso",
      "email": "budi@warungmaju.id",
      "role": "owner",
      "is_active": true
    },
    "status": 201
  }
  ```
- **Errors:** `409` (email sudah terdaftar), `422` (validasi gagal).

#### `GET /api/v1/admin/owners`
- **Auth:** Bearer (`superadmin`)
- **200 OK:**
  ```json
  {
    "message": "Owners retrieved",
    "data": [
      {
        "id": "01900000-0000-7000-8000-000000000002",
        "name": "Budi Santoso",
        "email": "budi@warungmaju.id",
        "is_active": true,
        "umkm_count": 2
      }
    ],
    "status": 200
  }
  ```

#### `GET /api/v1/admin/umkms`
- **Auth:** Bearer (`superadmin`)
- **200 OK:** (`owner_id` tidak disertakan bila UMKM belum punya owner)
  ```json
  {
    "message": "UMKMs retrieved",
    "data": [
      {
        "id": "01900000-0000-7000-8000-000000000010",
        "owner_id": "01900000-0000-7000-8000-000000000002",
        "name": "Warung Maju Jaya",
        "phone": "08123456789",
        "address": "Jl. Merdeka No. 10, Jakarta",
        "is_active": true,
        "branch_count": 2
      }
    ],
    "status": 200
  }
  ```

#### `GET /api/v1/admin/umkms/:id`
- **Auth:** Bearer (`superadmin`)
- **200 OK:** Single `umkm` object di dalam `data`.

#### `GET /api/v1/admin/umkms/:id/branches`
- **Auth:** Bearer (`superadmin`)
- **200 OK:** Array of `Branch` di dalam `data`.

#### `PATCH /api/v1/admin/umkms/:id/status`
- **Auth:** Bearer (`superadmin`)
- **Request:** `{ "is_active": false }`
- **200 OK:** `{ "message": "UMKM status updated", "data": null, "status": 200 }`
- UMKM nonaktif hilang dari akses owner (lihat aturan akses di atas); owner tetap bisa login dan memakai UMKM lain miliknya.

### 3.2 Owner & Branch Admin (`/api/v1/umkms`, `/api/v1/umkm`, `/api/v1/branches`)

#### `POST /api/v1/umkms`
- **Auth:** Bearer (`owner`)
- **Request:** (`name` wajib; `phone`, `address` opsional)
  ```json
  { "name": "Warung Maju Jaya", "phone": "08123456789", "address": "Jl. Merdeka No. 10, Jakarta" }
  ```
- **201 Created:** UMKM langsung aktif dengan `owner_id` = owner pemanggil.
  ```json
  {
    "message": "UMKM created",
    "data": {
      "id": "01900000-0000-7000-8000-000000000010",
      "owner_id": "01900000-0000-7000-8000-000000000002",
      "name": "Warung Maju Jaya",
      "phone": "08123456789",
      "address": "Jl. Merdeka No. 10, Jakarta",
      "is_active": true
    },
    "status": 201
  }
  ```
- **Errors:** `422` (validasi gagal).

#### `GET /api/v1/umkms`
- **Auth:** Bearer (`owner`)
- **200 OK:** Array of `UMKM` aktif milik owner (beserta `owner_id`, `branch_count`, dan `branches`) di dalam `data`; `[]` bila owner belum punya UMKM. `branches` berisi cabang UMKM tersebut (`id`, `umkm_id`, `name`, `address`, `phone`, `is_active`), tanpa cabang yang sudah dihapus; `[]` bila belum ada cabang.

#### `PATCH /api/v1/umkms/:id`
- **Auth:** Bearer (`owner`)
- **Request:** `{ "name": "...", "phone": "...", "address": "..." }` (semua field opsional; `name` bila dikirim tidak boleh kosong)
- **200 OK:** Updated `UMKM` di dalam `data` (`"message": "UMKM updated"`).
- **Errors:** `404` (UMKM bukan milik owner atau nonaktif), `422` (validasi gagal).

#### `GET /api/v1/umkm`
- **Auth:** Bearer (`branch_admin`)
- **200 OK:** Mengembalikan detail UMKM cabang milik `branch_admin` (`data` = `UMKM` object).
- **Errors:** `400` untuk `owner` — owner memakai `GET /api/v1/umkms`:
  ```json
  { "message": "use GET /umkms", "data": null, "status": 400 }
  ```

#### `POST /api/v1/branches`
- **Auth:** Bearer (`owner`)
- **Request:** (`umkm_id` wajib, UUID UMKM milik owner; `name` wajib)
  ```json
  { "umkm_id": "01900000-0000-7000-8000-000000000010", "name": "Cabang Sudirman", "address": "Jl. Sudirman No. 5", "phone": "08129998887" }
  ```
- **201 Created:**
  ```json
  {
    "message": "Branch created",
    "data": {
      "id": "01900000-0000-7000-8000-000000000020",
      "umkm_id": "01900000-0000-7000-8000-000000000010",
      "name": "Cabang Sudirman",
      "address": "Jl. Sudirman No. 5",
      "phone": "08129998887",
      "is_active": true
    },
    "status": 201
  }
  ```
- **Errors:** `404` (`umkm_id` bukan milik owner atau nonaktif), `422` (validasi gagal, termasuk `umkm_id` kosong/bukan UUID).

#### `GET /api/v1/branches`
- **Auth:** Bearer (`owner`)
- **Query:** `?umkm_id=` (opsional; tanpa query → cabang dari semua UMKM milik owner)
- **200 OK:** Array of `Branch` di dalam `data`.
- **Errors:** `404` (`umkm_id` bukan milik owner).

#### `PATCH /api/v1/branches/:id`
- **Auth:** Bearer (`owner`) — berlaku juga untuk seluruh `/branches/:id/*`: cabang harus milik salah satu UMKM owner, selain itu `404`.
- **Request:** `{ "name": "...", "address": "...", "phone": "...", "is_active": true }` (semua field opsional)
- **200 OK:** Updated `Branch` di dalam `data`.

#### `GET /api/v1/branches/:id/settings` & `PUT /api/v1/branches/:id/settings`
- **Auth:** Bearer (`owner`, `branch_admin` hanya untuk `branch_id` miliknya)
- **Request (`PUT`) / Response `data`:**
  ```json
  {
    "branch_id": "01900000-0000-7000-8000-000000000020",
    "setup_done": true,
    "store_name": "Warung Maju - Sudirman",
    "address": "Jl. Sudirman No. 5",
    "phone": "08129998887",
    "receipt_header": "Selamat Datang",
    "receipt_footer": "Terima kasih",
    "logo_url": "",
    "qris_image_url": "https://example.com/qris.png",
    "receipt_prefix": "INV",
    "daily_reset": true,
    "tax_enabled": true,
    "tax_name": "PPN",
    "tax_rate_bp": 1100,
    "tax_inclusive": false
  }
  ```

#### `POST /api/v1/branches/:id/web-users`
- **Auth:** Bearer (`owner`)
- **Request:** `{ "name": "Siti Admin", "email": "siti@warung.id", "password": "secret123" }`
- **201 Created:** `{ "message": "Branch web user created", "data": { "id": "...", "role": "branch_admin" }, "status": 201 }`
- **Errors:** `404` (cabang bukan milik owner atau UMKM-nya nonaktif), `409` (email sudah terdaftar), `422` (validasi gagal; `password` minimal 6 karakter).

#### `GET /api/v1/web-users`
- **Auth:** Bearer (`owner`)
- **Query:** `?umkm_id=` (opsional; tanpa filter = admin cabang di semua UMKM milik owner, UMKM bukan milik owner → `404`)
- **200 OK:**
  ```json
  {
    "message": "Branch web users retrieved",
    "data": [
      {
        "id": "...",
        "branch_id": "...",
        "branch_name": "Cabang Sudirman",
        "umkm_id": "...",
        "name": "Siti Admin",
        "email": "siti@warung.id",
        "is_active": true
      }
    ],
    "status": 200
  }
  ```
  Owner tanpa UMKM mendapat `"data": []`.

#### `POST /api/v1/branches/:id/staff`
- **Auth:** Bearer (`owner`)
- **Request:** `{ "name": "Andi Kasir", "role": "cashier", "pin": "1234" }` (`role`: `branch_admin` | `cashier`, `pin`: 4–8 karakter)
- **201 Created:** `{ "message": "Staff created", "data": { "id": "...", "branch_id": "...", "name": "Andi Kasir", "role": "cashier", "is_active": true }, "status": 201 }`
- **Errors:** `409` (PIN duplikat di cabang yang sama).

#### `GET /api/v1/branches/:id/staff`
- **Auth:** Bearer (`owner`)
- **200 OK:** Array of `Staff` di dalam `data`.

#### `PATCH /api/v1/branches/:id/staff/:staffId`
- **Auth:** Bearer (`owner`)
- **Request:** `{ "name": "...", "role": "cashier", "is_active": true }`
- **200 OK:** Updated `Staff` di dalam `data`.

#### `PATCH /api/v1/branches/:id/staff/:staffId/pin`
- **Auth:** Bearer (`owner`)
- **Request:** `{ "pin": "5678" }`
- **200 OK:** `{ "message": "PIN updated", "data": null, "status": 200 }`

---

## 4. Licensing, Subscriptions & Notifications

### 4.1 Superadmin (`/api/v1/admin/*`)

#### `GET /api/v1/admin/subscriptions`
- **Auth:** Bearer (`superadmin`)
- **Query:** `?status=pending|confirmed|rejected&umkm_id=&branch_id=`
- **200 OK:** Array of `SubscriptionTransaction` di dalam `data`. Tiap item memuat `has_proof` (boolean), `umkm_name`, `branch_name`; item `confirmed` juga memuat `license_key` dan `expires_at`. Path file bukti tidak pernah dikirim; unduh lewat `GET /api/v1/subscriptions/:id/proof`.

#### `GET /api/v1/admin/subscriptions/:id/default-expiry`
- **Auth:** Bearer (`superadmin`)
- **200 OK:** `{ "message": "Default expiry calculated", "data": { "expires_at": "YYYY-MM-DD" }, "status": 200 }` — 30 hari setelah tanggal terakhir dari (hari ini WIB, akhir periode lisensi cabang saat ini).
- **Errors:** `404` (langganan tidak ada).

#### `PATCH /api/v1/admin/subscriptions/:id/confirm`
- **Auth:** Bearer (`superadmin`)
- **Request:** `{ "expires_at": "YYYY-MM-DD", "notes": "Transfer BCA terverifikasi" }` — `expires_at` wajib, `notes` opsional. `expires_at` adalah hari pertama tablet terkunci (WIB).
- **200 OK:** `BranchLicense` baru di dalam `data` (`license_key`, `status: "active"`, `duration_days`, `expires_at`). Format key: `POS1.<base64url(payload JSON)>.<base64url(signature Ed25519)>` tanpa padding; payload `{"lid":"<license_id>","bid":"<branch_id>","exp":"YYYY-MM-DD"}`.
- **Errors:** `422` `"expires_at must be a YYYY-MM-DD date after today and at most 366 days ahead"`; `404` (langganan tidak ada); `409` `"Resource is not in a valid state for this action"` (bukan `pending`).

#### `PATCH /api/v1/admin/subscriptions/:id/reject`
- **Auth:** Bearer (`superadmin`)
- **Request:** `{ "notes": "Bukti transfer tidak terbaca" }`
- **200 OK:** `{ "message": "Subscription rejected", "data": null, "status": 200 }`

#### `GET /api/v1/admin/licenses`
- **Auth:** Bearer (`superadmin`)
- **Query:** `?umkm_id=&branch_id=&status=`
- **200 OK:** Array of `BranchLicense` di dalam `data`.

#### `PATCH /api/v1/admin/licenses/:id/revoke`
- **Auth:** Bearer (`superadmin`)
- **200 OK:** `{ "message": "License revoked", "data": null, "status": 200 }`

### 4.2 Owner (`/api/v1/branches/:id/*`, `/api/v1/notifications`)

Langganan dan lisensi tetap per cabang; cabang `:id` harus milik salah satu UMKM owner, selain itu `404`.

#### `POST /api/v1/branches/:id/subscriptions`
- **Auth:** Bearer (`owner`)
- **Request:** `multipart/form-data` dengan field `proof` (file, wajib), `payment_method` (`transfer` | `qris`, wajib), `notes` (opsional).
- **201 Created:** `{ "message": "Subscription submitted", "data": SubscriptionTransaction, "status": 201 }` (`amount: 30000`, `status: "pending"`, `has_proof: true`).
- **Errors:**
  - `422` `"Payment proof must be a multipart upload of at most 5 MB"` (bukan multipart / body terlalu besar)
  - `422` `"payment_method must be transfer or qris"`
  - `422` `"proof is required"`
  - `422` `"Payment proof must be a JPEG, PNG, WEBP or PDF file of at most 5 MB"` (jenis dideteksi dari isi file, maks 5 MB)
  - `409` `"Payment already pending"` (cabang masih punya pembayaran `pending`)
  - `404` (cabang bukan milik owner)

#### `GET /api/v1/branches/:id/subscriptions`
- **Auth:** Bearer (`owner`)
- **200 OK:** Array of `SubscriptionTransaction` di dalam `data`; item `confirmed` memuat `license_key` dan `expires_at`.

#### `GET /api/v1/subscriptions/:id/proof`
- **Auth:** Bearer (`superadmin`, atau `owner` pemilik cabang langganan)
- **200 OK:** Isi file bukti (`Content-Type` `image/jpeg` | `image/png` | `image/webp` | `application/pdf`, `Content-Disposition: inline`, `X-Content-Type-Options: nosniff`).
- **Errors:** `404` (langganan tidak ada, bukan milik owner, atau file tidak ada).

#### `GET /api/v1/branches/:id/licenses`
- **Auth:** Bearer (`owner`)
- **200 OK:**
  ```json
  {
    "message": "Licenses retrieved",
    "data": {
      "licenses": [],
      "active_until": "2026-12-28T00:00:00Z"
    },
    "status": 200
  }
  ```

Endpoint `POST /api/v1/branches/:id/licenses/activate` dihapus; tablet membuka kunci lewat `POST /api/v1/licenses/verify`.

#### `GET /api/v1/notifications`
- **Auth:** Bearer (`owner`)
- **Query:** `?umkm_id=` (opsional; tanpa query → notifikasi dari semua UMKM milik owner)
- **200 OK:** Array of `Notification` di dalam `data`.
- **Errors:** `404` (`umkm_id` bukan milik owner).

#### `PATCH /api/v1/notifications/:id/read`
- **Auth:** Bearer (`owner`) — notifikasi harus milik salah satu UMKM owner, selain itu `404`.
- **200 OK:** `{ "message": "Notification marked as read", "data": null, "status": 200 }`

### 4.3 Publik / Tablet (`/api/v1/licenses/*`, tanpa auth)

#### `GET /api/v1/licenses/public-key`
- **Auth:** tidak ada
- **200 OK:** `{ "message": "Public key retrieved", "data": { "algorithm": "ed25519", "public_key": "<base64 std, 32 byte>" }, "status": 200 }`

#### `POST /api/v1/licenses/verify`
- **Auth:** tidak ada (key bertanda tangan adalah kredensialnya)
- **Request:** `{ "license_key": "POS1.<payload>.<signature>" }`
- **200 OK:** `{ "message": "License verified", "data": { "branch_id": "...", "branch_name": "...", "umkm_name": "...", "expires_at": "YYYY-MM-DD", "sync_token": "<jwt>" }, "status": 200 }` — verifikasi pertama menandai lisensi `active`. Key valid bila tanggal hari ini (WIB) < `exp`.
- **`sync_token`:** JWT perangkat (`role: "device"`, `umkm_id`, `branch_id`, `license_id`, tanpa `sub`) untuk `POST /api/v1/sync`, ditandatangani dengan secret yang sama dengan token web. Berlaku sampai **90 hari setelah `expires_at`** lisensi, karena tablet dengan lisensi habis tetap boleh mengirim sisa datanya. Simpan di tablet, kirim sebagai `Authorization: Bearer <sync_token>`. Token ini hanya diterima `POST /sync`; endpoint web menolaknya dengan `401`. Setiap verifikasi yang berhasil menerbitkan token baru.
- **Errors:**
  - `422` `"Invalid license key"` (format/tanda tangan salah atau key tidak dikenal)
  - `403` `"License revoked"`
  - `403` `"License expired"`
  - `403` `"Branch inactive"` (cabang atau UMKM nonaktif)

---

## 5. Transactions (`/api/v1/transactions`)

### `GET /api/v1/transactions`
- **Auth:** Bearer (`owner`, `branch_admin`) — untuk `branch_admin`, `branch_id` selalu diambil dari JWT (query `branch_id` diabaikan); token `branch_admin` tanpa cabang → `403`.
- **Query:** `?page=1&limit=50&umkm_id=&branch_id=&cashier_id=&payment_method=&status=&from=YYYY-MM-DD&to=YYYY-MM-DD` — `page` 1–1000000 (di luar itu `422`); `umkm_id` opsional untuk `owner` (tanpa query → semua UMKM milik owner; bukan milik → `404`).
- **200 OK (Paginated):**
  ```json
  {
    "message": "Transactions retrieved",
    "data": [
      {
        "id": "...",
        "branch_id": "...",
        "cashier_id": "...",
        "receipt_no": "INV-20261128-0001",
        "business_date": "2026-11-28",
        "order_type": "Dine in",
        "payment_method": "cash",
        "subtotal": 25000,
        "tax_amount": 0,
        "total": 25000,
        "received": 50000,
        "change_amount": 25000,
        "status": "completed",
        "delivery_fee": null,
        "delivery_fee_charged": false,
        "delivery_courier": null,
        "created_at": "2026-11-28T08:00:00Z"
      }
    ],
    "meta": {
      "current_page": 1,
      "per_page": 50,
      "total": 1,
      "last_page": 1,
      "from": 1,
      "to": 1
    },
    "status": 200
  }
  ```

- **Field ongkir (hasil sync tablet):** `delivery_fee` (integer Rupiah atau `null`), `delivery_fee_charged` (boolean; `true` bila ongkir ditagih ke pelanggan dan ikut di `total`) dan `delivery_courier` (string atau `null`). Transaksi lama tanpa data ongkir: `null`, `false`, `null`.
- **Nomor struk tidak unik di server.** Tablet yang di-restore, dipasang ulang, atau diganti bisa memakai ulang nomor struk; kedua transaksi tetap tersimpan dan tampil, jadi list bisa memuat dua struk dengan `receipt_no` sama. Identitas transaksi hanya `id`.

### `GET /api/v1/transactions/:id`
- **Auth:** Bearer (`owner`, `branch_admin`) — transaksi cabang lain → `404` untuk `branch_admin`; transaksi di luar UMKM milik owner → `404` untuk `owner`.
- **200 OK:** Detail transaksi beserta array `items` (`id`, `product_id`, `product_name`, `price`, `qty`, `line_total`, `hpp`) di dalam `data`, dan field ongkir yang sama dengan list. `hpp` per item adalah snapshot HPP saat transaksi (integer Rupiah per unit); `null` bila produk belum punya HPP saat itu.

---

## 6. Reports (`/api/v1/reports`)

### `GET /api/v1/reports/summary`
- **Auth:** Bearer (`owner`, `branch_admin`) — untuk `branch_admin`, `branch_id` selalu diambil dari JWT (query `branch_id` diabaikan); token `branch_admin` tanpa cabang → `403`.
- **Query:** `?from=YYYY-MM-DD&to=YYYY-MM-DD&period=daily|monthly&umkm_id=&branch_id=` (`from` & `to` wajib; `umkm_id` opsional untuk `owner`: tanpa query → gabungan semua UMKM milik owner, bukan milik → `404`)
- **200 OK:** Ringkasan agregat penjualan, jumlah transaksi, breakdown metode pembayaran, dan breakdown per cabang di dalam `data`. Owner tanpa UMKM → ringkasan kosong (array breakdown `[]`).
- **Omzet tidak memuat ongkir yang ditagih ke pelanggan:** tiap transaksi dihitung `total − delivery_fee` bila `delivery_fee_charged = true`, selain itu `total`. Berlaku untuk `totals.revenue`, breakdown metode pembayaran, per cabang, dan `series`.

### `GET /api/v1/reports/bep`
- **Auth:** Bearer (`owner`, `branch_admin`) — aturan akses sama dengan `/reports/summary` (`branch_admin` dipaksa ke cabangnya dari JWT, `umkm_id`/`branch_id` milik orang lain → `404`).
- **Query:** `?from=YYYY-MM-DD&to=YYYY-MM-DD&umkm_id=&branch_id=` (`from` & `to` wajib, `to` tidak boleh sebelum `from`, selain itu `422`). `period` diabaikan.
- **200 OK:** `data` memuat `from`, `to`, dan `branches`: satu entri per cabang dalam scope (urut dari cabang tertua), termasuk cabang tanpa data (angka 0). Cabang yang dihapus tidak muncul.
  ```json
  {
    "message": "BEP report retrieved",
    "data": {
      "from": "2026-12-01",
      "to": "2026-12-31",
      "branches": [
        {
          "branch_id": "01900000-0000-7000-8000-000000000020",
          "branch_name": "Cabang Sudirman",
          "umkm_id": "01900000-0000-7000-8000-000000000010",
          "last_synced_at": "2026-12-12T03:00:00Z",
          "days_open": 27,
          "sales": 24000000,
          "sales_with_hpp": 24000000,
          "variable_cost": 13267200,
          "fixed_cost": 7400000,
          "contribution_margin": 10732800,
          "contribution_ratio_bp": 4472,
          "bep_rupiah": 16547406,
          "daily_target": 612867,
          "progress_bp": 14504,
          "remaining_daily_target": 0,
          "profit": 3332800,
          "margin_of_safety_bp": 3105,
          "missing_hpp": { "products": 0, "sales": 0 }
        }
      ]
    },
    "status": 200
  }
  ```
- **Rumus** (sama dengan `bep_report.dart` di tablet; hanya transaksi `completed` dalam periode dan pengeluaran yang belum dihapus):
  - `sales` = Σ `line_total` semua item (harga yang benar-benar dibayar, termasuk harga event; ongkir dan pajak tidak ikut). `sales_with_hpp` dan `variable_cost` (Σ `hpp × qty`) hanya menghitung item yang punya HPP; item tanpa HPP tidak pernah dihitung sebagai biaya 0.
  - `fixed_cost` = pengeluaran `fixed` yang bukan tagihan PLN + max(0, tagihan PLN − listrik variabel), dengan listrik variabel = Σ `qty × electricity_per_portion` item ber-HPP.
  - `contribution_margin` = `sales_with_hpp − variable_cost`; `profit` = `contribution_margin − fixed_cost`.
  - `contribution_ratio_bp` = margin / `sales_with_hpp` (basis points); `bep_rupiah` = `fixed_cost × sales_with_hpp / contribution_margin`; `margin_of_safety_bp` = `profit / contribution_margin`.
  - `days_open` = hari dalam periode di luar libur mingguan (`work_days_per_week` 6: Minggu libur; 5: Sabtu dan Minggu libur; 7: tidak ada) dan `closed_dates`. Cabang yang belum pernah sync memakai 6 hari.
  - `daily_target` = ceil(`bep_rupiah` / `days_open`); `progress_bp` = `sales_with_hpp / bep_rupiah` untuk seluruh periode.
  - `remaining_daily_target` = ceil((`bep_rupiah` − `sales_with_hpp`) / hari buka tersisa termasuk hari ini); `0` bila BEP sudah tercapai. "Hari ini" memakai tanggal WIB.
  - Pembulatan setengah ke atas, sekali, dari pecahan persisnya; `margin_of_safety_bp` yang negatif dibulatkan menjauhi nol.
- **Nilai `null`:** `contribution_ratio_bp` bila `sales_with_hpp` = 0; `bep_rupiah`, `daily_target`, `progress_bp`, `margin_of_safety_bp` bila margin ≤ 0 (BEP tidak bisa dihitung); `daily_target` juga bila `days_open` = 0; `remaining_daily_target` bila hari ini (WIB) di luar periode, atau BEP belum tercapai tetapi tidak ada hari buka tersisa. Key selalu ada di response.
- **`missing_hpp`:** `products` = jumlah produk yang tidak bisa dihitung biayanya (produk aktif tanpa HPP, ditambah produk yang terjual di periode pada item tanpa HPP), `sales` = omzet item tanpa HPP (`sales − sales_with_hpp`). Angka BEP hanya memakai item ber-HPP; tampilkan `missing_hpp` agar owner tahu BEP belum lengkap. **Kasus tepi:** produk yang terjual pada item ber-HPP tetapi kini nonaktif dan tanpa HPP tidak dihitung di `missing_hpp.products` (hanya produk aktif tanpa HPP atau item tanpa HPP yang dihitung), jadi angkanya bisa berbeda dari tablet.
- **`last_synced_at`:** waktu sync terakhir cabang (`sync_logs.synced_at` terbaru); `null` bila tablet belum pernah sync.

### `GET /api/v1/reports/finance`
- **Auth:** Bearer (`owner`, `branch_admin`) — aturan akses sama dengan `/reports/bep`.
- **Query:** `?from=YYYY-MM-DD&to=YYYY-MM-DD&period=daily|monthly&umkm_id=&branch_id=` (`from` & `to` wajib; `period` default `daily`).
- **200 OK:** `data` memuat `from`, `to`, `period`, `branches` (per cabang, memuat `branch_id`, `branch_name`, `umkm_id`, `last_synced_at` seperti BEP), `total` (jumlah semua cabang dalam scope), dan `series`. **Cabang yang sudah dihapus (soft delete) tidak ikut** di `branches`, `total`, maupun `series` (transaksi dan pengeluarannya diabaikan).
  ```json
  {
    "message": "Finance report retrieved",
    "data": {
      "from": "2026-12-01",
      "to": "2026-12-31",
      "period": "daily",
      "branches": [
        {
          "branch_id": "01900000-0000-7000-8000-000000000020",
          "branch_name": "Cabang Sudirman",
          "umkm_id": "01900000-0000-7000-8000-000000000010",
          "last_synced_at": "2026-12-12T03:00:00Z",
          "sales": 24000000,
          "tax_amount": 0,
          "hpp": 13267200,
          "sales_without_hpp": 0,
          "fixed_cost": 7400000,
          "profit": 3332800,
          "cash_out": 7400000,
          "cash_flow": 16600000,
          "expenses_by_category": { "Sewa": 2500000, "Gaji": 4900000 },
          "expenses_by_cost_type": { "fixed": 7400000 }
        }
      ],
      "total": { "sales": 24000000, "...": "field yang sama dengan satu cabang, tanpa identitas cabang" },
      "series": [
        { "date": "2026-12-01", "sales": 800000, "hpp": 442240, "cash_out": 2500000, "cash_flow": -1700000 }
      ]
    },
    "status": 200
  }
  ```
- **Field:** `sales` (Σ `line_total`, seperti BEP), `tax_amount` (Σ pajak transaksi), `hpp` (Σ `hpp × qty` item ber-HPP), `sales_without_hpp` (omzet item tanpa HPP), `fixed_cost` dan `profit` (rumus sama dengan BEP, jadi `profit` sama dengan `profit` di `/reports/bep` untuk periode yang sama), `cash_out` (semua pengeluaran), `cash_flow` (`sales − cash_out`), `expenses_by_category` dan `expenses_by_cost_type` (map nama → total Rupiah, `{}` bila kosong).
- **`total`:** semua angka, termasuk `fixed_cost` dan `profit`, adalah jumlah angka per cabang (aturan PLN `max(0, …)` dihitung per cabang).
- **`series`:** satu deret gabungan semua cabang dalam scope (satu cabang lewat `branch_id`), per hari (`daily`) atau per bulan (`monthly`, `date` = tanggal 1 bulan itu), hanya berisi `sales`, `hpp`, `cash_out`, `cash_flow`. `fixed_cost` dan `profit` sengaja tidak ada di `series`: sewa dan tagihan PLN jatuh di satu tanggal sehingga angka harian menyesatkan dan jumlahnya tidak sama dengan total periode. Hanya tanggal yang punya data yang muncul.
- Owner tanpa UMKM → `branches: []`, `series: []`, `total` bernilai 0.

---

## 7. Attendances (`/api/v1/attendances`)

### `GET /api/v1/attendances`
- **Auth:** Bearer (`owner`)
- **Query:** `?from=YYYY-MM-DD&to=YYYY-MM-DD&umkm_id=&branch_id=&staff_id=` (`from` & `to` wajib; `umkm_id` opsional: tanpa query → semua UMKM milik owner, bukan milik → `404`)
- **200 OK:** Array of `Attendance` (`id`, `branch_id`, `staff_id`, `business_date`, `clock_in_at`, `clock_out_at`) di dalam `data`.

---

## 8. Stocks (`/api/v1/stocks`)

Stok adalah hasil sync dari tablet (nilai terakhir yang dikirim tablet); web hanya membaca.

### `GET /api/v1/stocks`
- **Auth:** Bearer (`owner`, `branch_admin`) — `branch_admin` dipaksa ke cabangnya dari JWT (query `branch_id` diabaikan); token `branch_admin` tanpa cabang → `403`.
- **Query:** `?page=1&limit=50&umkm_id=&branch_id=&search=&low_stock=true` — `page` 1–1000000 (di luar itu `422`); `limit` 1–200 (default 50); `umkm_id` opsional untuk `owner` (bukan milik → `404`); `branch_id` harus cabang dalam scope, selain itu `404`; `search` mencocokkan **nama produk** (tanpa membedakan huruf besar/kecil); `low_stock=true` hanya produk dengan `stock <= min_stock`. `from`/`to` tidak dipakai. Nilai tidak valid → `422`.
- **200 OK (Paginated):** produk yang belum dihapus, diurutkan menurut nama cabang, nama produk. Produk yang tidak ada lagi di daftar produk tablet ikut hilang dari list. **Cabang yang sudah dihapus (soft delete) tidak muncul**: produknya tidak ikut di list maupun di `meta.total`.
  ```json
  {
    "message": "Stocks retrieved",
    "data": [
      {
        "id": "...",
        "branch_id": "...",
        "branch_name": "Cabang Sudirman",
        "category_name": "Makanan",
        "name": "Nasi Ayam Goreng",
        "sku": "MKN-001",
        "price": 20000,
        "stock": 35,
        "min_stock": 10,
        "active": true,
        "is_low": false,
        "updated_at": "2026-12-12T01:00:00Z"
      }
    ],
    "meta": { "current_page": 1, "per_page": 50, "total": 1, "last_page": 1, "from": 1, "to": 1 },
    "status": 200
  }
  ```
- `sku` bernilai `null` bila kosong. `stock` boleh negatif (penjualan melebihi stok di tablet). `is_low` = `stock <= min_stock`. `updated_at` adalah waktu ubah produk di tablet.

---

### `GET /api/v1/expenses` (Read-Only)
- **Auth:** Bearer token `owner` atau `branch_admin` (`branch_admin` otomatis terkunci ke `branch_id` miliknya).
- **Query params (opsional):** `umkm_id`, `branch_id`, `from`, `to` (`YYYY-MM-DD`), `category`, `cost_type` (`variable`|`fixed`), `payment_source` (`cash`|`non_cash`), `page` (default `1`), `limit` (default `50`, max `200`).
- **200 OK (`Paginated`):** daftar pengeluaran hasil sync tablet (`deleted_at IS NULL`, urut `business_date DESC, created_at DESC`), tiap item memuat:
  `id`, `umkm_id`, `branch_id`, `branch_name`, `business_date`, `category`, `item`, `note`, `qty`, `amount`, `payment_source`, `cost_type`, `is_pln_bill`, `created_at`, `updated_at`.

## 9. Tablet Sync (`/api/v1/sync`)

Tablet mengirim datanya ke server; server menyimpan per cabang dan menghitung BEP serta laporan keuangan dari data itu.

### `POST /api/v1/sync`
- **Auth:** Bearer **device token** (`sync_token` dari `POST /licenses/verify`). Token web (`owner`, `branch_admin`, `superadmin`) → `403`; token hilang, rusak, atau kedaluwarsa → `401`. `umkm_id` dan `branch_id` selalu diambil dari token, tidak pernah dari body.
- **Pengecekan tiap request:** lisensi dicabut → `403` `code: "LICENSE_REVOKED"`; lisensi tidak ada/bukan milik cabang token, atau cabang atau UMKM sudah dihapus → `401`. Lisensi yang sudah habis (selama token masih berlaku) dan cabang/UMKM yang hanya dinonaktifkan **tetap boleh sync**.
- **Request:** semua array opsional; `device_id` wajib (maks 64 karakter).
  ```json
  {
    "device_id": "tablet-abc",
    "settings": { "work_days_per_week": 6, "closed_dates": ["2026-12-25"] },
    "categories": [
      { "id": "<uuid>", "name": "Makanan", "active": true,
        "created_at": "2026-12-01T01:00:00Z", "updated_at": "2026-12-01T01:00:00Z", "deleted_at": null }
    ],
    "products": [
      { "id": "<uuid>", "category_id": "<uuid>", "name": "Nasi Ayam", "sku": null, "price": 20000,
        "stock": 12, "min_stock": 5, "active": true, "hpp": 11056, "electricity_per_portion": 26,
        "created_at": "2026-12-01T01:00:00Z", "updated_at": "2026-12-01T01:00:00Z", "deleted_at": null }
    ],
    "transactions": [
      { "id": "<uuid>", "receipt_no": "INV-001", "business_date": "2026-12-11", "order_type": "Delivery",
        "payment_method": "cash", "subtotal": 20000, "tax_name": "PPN", "tax_rate_bp": 1100,
        "tax_inclusive": false, "tax_amount": 2200, "total": 32200, "received": 32200, "change_amount": 0,
        "status": "completed", "void_reason": null, "voided_at": null,
        "delivery_fee": 10000, "delivery_fee_charged": true, "delivery_courier": "Gojek",
        "created_at": "2026-12-11T05:00:00Z", "updated_at": "2026-12-11T05:00:00Z",
        "items": [
          { "id": "<uuid>", "product_id": "<uuid>", "product_name": "Nasi Ayam", "price": 20000, "qty": 1,
            "line_total": 20000, "hpp": 11056,
            "created_at": "2026-12-11T05:00:00Z", "updated_at": "2026-12-11T05:00:00Z" }
        ] }
    ],
    "expenses": [
      { "id": "<uuid>", "business_date": "2026-12-11", "category": "Sewa", "item": null, "note": null,
        "qty": 1, "amount": 2500000, "payment_source": "cash", "cost_type": "fixed", "is_pln_bill": false,
        "created_at": "2026-12-11T10:00:00Z", "updated_at": "2026-12-11T10:00:00Z", "deleted_at": null }
    ]
  }
  ```
- **Format dan batas nilai:**
  - `id`, `category_id`, `product_id`: UUID. Tanggal (`business_date`, `closed_dates`): `YYYY-MM-DD`. `created_at`, `updated_at` wajib (RFC3339); `created_at`/`updated_at` yang tersimpan adalah waktu dari tablet.
  - Uang, `stock`, `qty`, basis points: integer, maksimum 2147483647. Uang dan `min_stock` ≥ 0, `qty` ≥ 1, `stock` boleh negatif. `hpp` `null` = HPP belum diatur. `electricity_per_portion` = biaya listrik alat per porsi menurut hitungan tablet (0 bila tidak ada). `delivery_fee` `null` bila bukan pesanan delivery.
  - `payment_method`: `cash` | `qris_manual`. `status`: `completed` | `void`. `payment_source`: `cash` | `non_cash`. `cost_type`: `variable` | `fixed`. `work_days_per_week`: 5–7.
  - Maksimal **5 MB** per request. Hanya `transactions` yang dibatasi jumlahnya: **500 transaksi** per request (lebih dari itu `422`). `categories`, `products`, dan `expenses` tidak punya batas jumlah selain batas 5 MB. Bagi data besar menjadi beberapa request (kirim `products` pada satu request saja; lihat aturan di bawah).
- **Urutan tulis di server:** `settings`, `categories`, `products`, `transactions` beserta `items`, `expenses`. Satu request diproses dalam satu transaksi database.
- **Idempoten:** mengirim data yang sama berulang kali aman, hasil dan angka laporan tidak berubah.
  - **Transaksi, item, dan pengeluaran** di-upsert berdasarkan `id`. Data masuk dipakai bila `updated_at`-nya sama atau lebih baru dari yang tersimpan; data lebih lama diabaikan tetapi tetap dihitung `accepted`. Aturan ini berlaku terpisah untuk transaksi dan tiap item (tablet bisa mengisi HPP item lama tanpa mengubah transaksinya).
  - **Item transaksi hanya di-upsert, tidak pernah dihapus.** Item yang dihapus di tablet (tidak lagi ada di `items` transaksi) tetap tersimpan di server dan tetap dihitung di laporan. Sebuah `id` item juga tetap menempel pada transaksi tempat ia pertama disimpan: mengirimnya di bawah transaksi lain ditolak `CONFLICT` (entity `transactions`), transaksi itu tidak disimpan.
  - **`settings`, `categories`, dan `products` selalu menimpa** (tablet adalah satu-satunya sumber).
  - **`products` adalah daftar lengkap.** Produk cabang itu yang tidak ada di daftar ditandai terhapus (dan hilang dari `/stocks`). Tanpa key `products` tidak ada yang berubah; `"products": []` menghapus semua produk cabang itu. Produk yang ditolak (ada di `rejected`) tetap dianggap ada dan tidak dihapus.
  - `id` yang sudah dimiliki cabang lain ditolak `CONFLICT` tanpa menyebut pemiliknya. `category_id` produk dan `product_id` item harus milik cabang yang sama, selain itu `REFERENCE_CONFLICT`.
  - **Nomor struk tidak unik di server:** dua transaksi dengan `receipt_no` sama (id berbeda) keduanya diterima dan masuk laporan.
- **Gagal per data, bukan per request:** tiap data ditulis dalam savepoint sendiri (transaksi dan itemnya satu kesatuan); yang gagal dilaporkan di `rejected`, sisanya tetap tersimpan, dan response tetap `200`.
- **200 OK:**
  ```json
  {
    "message": "Sync processed",
    "data": {
      "accepted": { "categories": 1, "products": 1, "transactions": 1, "expenses": 1 },
      "rejected": [
        { "entity": "transactions", "id": "<uuid>", "code": "VALIDATION_FAILED",
          "errors": { "items[0].qty": ["Must be at least 1 characters"] } }
      ],
      "synced_at": "2026-12-11T13:00:00Z"
    },
    "status": 200
  }
  ```
  - `accepted` selalu memuat empat key (`categories`, `products`, `transactions`, `expenses`); `settings` tidak dihitung. `rejected` selalu array (kosong bila semua diterima).
  - `rejected[].entity`: `categories` | `products` | `transactions` | `expenses`. `code`: `VALIDATION_FAILED` (dengan `errors` per field, path seperti `items[0].qty`; pesan memakai teks standar validator, mis. "Must be at least 1 characters" untuk angka), `CONFLICT`, `REFERENCE_CONFLICT`, `CONSTRAINT_VIOLATION`, atau kode data lain dari database.
  - Setiap request yang diproses mencatat satu baris `sync_logs` (`direction = push`, `records_count` = jumlah diterima, `status = failed` dengan ringkasan di `error_message` bila ada yang ditolak). "Sync terakhir" cabang (`last_synced_at` di laporan) = `synced_at` terbaru di `sync_logs`.
- **Error untuk seluruh request** (tidak ada yang disimpan):
  - `400` `BAD_REQUEST`: body bukan JSON yang valid, **atau satu field bertipe salah** (mis. `"qty": "x"`, tanggal bukan string). Satu data bertipe salah menggagalkan seluruh request, dan akan gagal lagi pada setiap pengiriman ulang.
  - `401`: token tidak valid/kedaluwarsa, lisensi tidak cocok dengan cabang, atau cabang/UMKM dihapus.
  - `403`: token bukan token perangkat; atau `LICENSE_REVOKED`.
  - `413` `PAYLOAD_TOO_LARGE`: body lebih dari 5 MB.
  - `422` `VALIDATION_FAILED`: `device_id` kosong atau lebih dari 64 karakter, `settings` tidak valid (`work_days_per_week` di luar 5–7, `closed_dates` bukan `YYYY-MM-DD`), atau lebih dari 500 transaksi. Kesalahan pada `settings` menolak seluruh request, bukan hanya `settings`.
  - `5xx`: kegagalan sistem (mis. database mati); seluruh request dibatalkan, kirim ulang.

**Aturan untuk tim mobile:**
1. **Kirim semua produk di setiap sync** (daftar lengkap, bukan hanya yang berubah). Listrik per porsi bisa berubah tanpa mengubah `updated_at`, dan server menghapus produk yang tidak ada di daftar. Jika data dibagi ke beberapa request, kirim `products` di satu request saja dan hilangkan key itu di request lain.
2. **Kirim ulang transaksi bila itemnya berubah** (mis. HPP item diisi belakangan), termasuk `updated_at` baru pada transaksi dan item yang berubah. Data dengan `updated_at` lebih lama daripada yang tersimpan diabaikan.
3. **Tandai `synced_at` (data sudah terkirim) hanya untuk data yang tidak ada di `rejected`.** Data yang ditolak harus diperbaiki atau dikirim ulang; `CONFLICT` berarti `id` milik cabang lain, `REFERENCE_CONFLICT` berarti referensi kategori/produk tidak ada di cabang ini (kirim `categories` dan `products` lebih dulu).
4. **Pastikan tipe JSON benar sebelum mengirim.** Satu field bertipe salah menghasilkan `400` untuk seluruh request dan tidak akan berhasil dengan mengirim ulang data yang sama; ini bug sisi tablet. Jangan mengulang tanpa batas.
5. `5xx` dan kegagalan jaringan aman diulang karena endpoint idempoten.
6. `401` → panggil ulang `POST /licenses/verify` untuk mendapat `sync_token` baru; `403 LICENSE_REVOKED` → hentikan sync cabang itu.
7. Nomor struk boleh dipakai ulang oleh tablet yang di-restore atau diganti; server tidak menolaknya.

---

## 10. Migrasi database (`0003_tablet_sync.sql`)

Folder `backend/migrations` hanya dijalankan Postgres saat volume dibuat pertama kali. Database yang sudah ada perlu menjalankan `0003` secara manual:

```bash
docker exec -i pos-postgres psql -U pos -d pos_umkm < backend/migrations/0003_tablet_sync.sql
```

- Migrasi dibungkus `BEGIN`/`COMMIT`, jadi kegagalan membatalkan semuanya.
- **Tidak bisa dijalankan dua kali:** `CREATE TABLE expenses` dan `DROP INDEX uq_transactions_branch_receipt` gagal pada database yang sudah dimigrasi. Karena dibungkus `BEGIN`/`COMMIT`, menjalankannya ulang gagal dengan bersih (tidak ada perubahan setengah jadi). Jalankan hanya sekali per database.
- Isi: tabel `expenses`; kolom baru `products.hpp`, `products.electricity_per_portion`, `transactions.delivery_*`, `transaction_items.hpp`, `branch_settings.work_days_per_week` dan `closed_dates`; indeks unik nomor struk diganti indeks biasa. Lihat [db.md](./db.md).

---

## 11. Seed / dummy data (hanya development)

`cd backend && go run ./cmd/seed` mengisi database development (butuh `DATABASE_URL`; `APP_ENV=development` atau `LICENSE_SIGNING_KEY` terisi karena seed menandatangani lisensi; `JWT_SECRET` harus sama dengan API agar device token yang dicetak diterima).

- **Akun dasar:** `admin@posumkm.id` (superadmin), `owner@warung.id` (owner), `branch@warung.id` (branch admin), semuanya `secret123`; kasir "Andi Kasir" (PIN `1234`).
- **Data dummy** (dikirim lewat penulis yang sama dengan `POST /sync`): dua cabang, **Cabang Sudirman** dan **Cabang Kemang**, masing-masing dengan 10 produk (3 kategori, stok dan `min_stock` bervariasi, ada produk yang stoknya di bawah batas), satu produk tanpa HPP, transaksi 30 hari terakhir (WIB) kecuali hari Minggu dan satu tanggal libur, harga event hari Jumat, pesanan delivery (sebagian ongkirnya ditagih), pajak PPN pada sebagian transaksi, satu transaksi `void` tiap hari Rabu, serta pengeluaran sewa/gaji/tagihan PLN (`fixed`) dan belanja bahan baku (`variable`). Tiap cabang juga mendapat satu baris `sync_logs` per run, sehingga `last_synced_at` terisi.
- **Lisensi:** satu lisensi aktif untuk Cabang Sudirman (90 hari dari hari seed dijalankan, ditandatangani dengan kunci yang sama dengan API). Key lisensinya bisa dilihat owner lewat `GET /api/v1/branches/:id/licenses`, lalu ditukar di `POST /licenses/verify` untuk mendapat `sync_token`.
- **Device token (dev saja):** seed mencetak satu JWT perangkat berlaku 90 hari untuk Cabang Sudirman. Tempel sebagai `sync_token` di Postman. Token ini hanya untuk development; jangan jalankan seed pada database produksi.
- **Aman diulang:** seluruh baris dummy memakai id tetap, jadi menjalankan seed lagi tidak menambah transaksi, pengeluaran, atau produk; hanya `sync_logs` bertambah satu baris per cabang per run. Karena daftar produk bersifat lengkap, produk lain pada Cabang Sudirman/Kemang yang tidak ada di daftar seed ditandai terhapus.
