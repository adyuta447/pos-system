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
- **`data` selalu ada:** Berisi payload saat sukses, `null` saat error (atau `{"errors": {...}}` pada `422`).
- **`meta` & `links`:** Hanya ada pada endpoint list yang menggunakan pagination. List kosong tetap mengembalikan `200` dengan `"data": []`.
- **Naming & Tipe Data:** Konsisten `snake_case`. Tanggal menggunakan ISO 8601 (`YYYY-MM-DD` atau `RFC3339`). Nominal uang menggunakan `integer` (Rupiah).
- **Auth Header:** `Authorization: Bearer <access_token>` untuk seluruh endpoint terproteksi.

### Standard Error Responses
- `400`: `{"message": "Bad request", "data": null, "status": 400}`
- `401`: `{"message": "Unauthenticated", "data": null, "status": 401}`
- `403`: `{"message": "You do not have permission to perform this action", "data": null, "status": 403}`
- `404`: `{"message": "Resource not found", "data": null, "status": 404}`
- `409`: `{"message": "Resource already exists", "data": null, "status": 409}`
- `422`: `{"message": "Validation failed", "data": {"errors": {"field": ["reason"]}}, "status": 422}`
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
- **200 OK:** Array of `UMKM` aktif milik owner (beserta `owner_id` dan `branch_count`) di dalam `data`; `[]` bila owner belum punya UMKM.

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
- **200 OK:** `{ "message": "License verified", "data": { "branch_id": "...", "branch_name": "...", "umkm_name": "...", "expires_at": "YYYY-MM-DD" }, "status": 200 }` — verifikasi pertama menandai lisensi `active`. Key valid bila tanggal hari ini (WIB) < `exp`.
- **Errors:**
  - `422` `"Invalid license key"` (format/tanda tangan salah atau key tidak dikenal)
  - `403` `"License revoked"`
  - `403` `"License expired"`
  - `403` `"Branch inactive"` (cabang atau UMKM nonaktif)

---

## 5. Transactions (`/api/v1/transactions`)

### `GET /api/v1/transactions`
- **Auth:** Bearer (`owner`, `branch_admin`) — untuk `branch_admin`, `branch_id` selalu diambil dari JWT (query `branch_id` diabaikan); token `branch_admin` tanpa cabang → `403`.
- **Query:** `?page=1&limit=50&umkm_id=&branch_id=&cashier_id=&payment_method=&status=&from=YYYY-MM-DD&to=YYYY-MM-DD` — `umkm_id` opsional untuk `owner` (tanpa query → semua UMKM milik owner; bukan milik → `404`).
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

### `GET /api/v1/transactions/:id`
- **Auth:** Bearer (`owner`, `branch_admin`) — transaksi cabang lain → `404` untuk `branch_admin`; transaksi di luar UMKM milik owner → `404` untuk `owner`.
- **200 OK:** Detail transaksi beserta array `items` (`product_id`, `product_name`, `price`, `qty`, `line_total`) di dalam `data`.

---

## 6. Reports (`/api/v1/reports`)

### `GET /api/v1/reports/summary`
- **Auth:** Bearer (`owner`, `branch_admin`) — untuk `branch_admin`, `branch_id` selalu diambil dari JWT (query `branch_id` diabaikan); token `branch_admin` tanpa cabang → `403`.
- **Query:** `?from=YYYY-MM-DD&to=YYYY-MM-DD&period=daily|monthly&umkm_id=&branch_id=` (`from` & `to` wajib; `umkm_id` opsional untuk `owner`: tanpa query → gabungan semua UMKM milik owner, bukan milik → `404`)
- **200 OK:** Ringkasan agregat penjualan, jumlah transaksi, breakdown metode pembayaran, dan breakdown per cabang di dalam `data`. Owner tanpa UMKM → ringkasan kosong (array breakdown `[]`).

---

## 7. Attendances (`/api/v1/attendances`)

### `GET /api/v1/attendances`
- **Auth:** Bearer (`owner`)
- **Query:** `?from=YYYY-MM-DD&to=YYYY-MM-DD&umkm_id=&branch_id=&staff_id=` (`from` & `to` wajib; `umkm_id` opsional: tanpa query → semua UMKM milik owner, bukan milik → `404`)
- **200 OK:** Array of `Attendance` (`id`, `branch_id`, `staff_id`, `business_date`, `clock_in_at`, `clock_out_at`) di dalam `data`.
