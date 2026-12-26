# Deploy ke Azure for Students

## 1. Buat resource di portal
Pakai subscription **Azure for Students**. VM dan database di region yang sama (Southeast Asia, atau region yang diizinkan akun Anda).

**VM**
- Ukuran `B2ats_v2` (cadangan: `B1s`), image Ubuntu 24.04 LTS x64
- Disk OS: Premium SSD 64 GB (P6)
- Login dengan SSH key
- Inbound: 80, 443, dan 22. Port 22 harus terbuka agar GitHub Actions bisa deploy; login tetap hanya dengan SSH key (jangan aktifkan login password)
- Setelah jadi: pada Public IP, isi **DNS name label** (menjadi `DOMAIN`)

**Azure Database for PostgreSQL Flexible Server**
- Versi 17, Burstable `B1ms`, storage 32 GB, high availability mati
- Networking: public access, firewall **hanya IP publik VM**
- Catat admin user dan password

## 2. Build image
Workflow `ci-cd` jalan saat ada push ke `main`. Tunggu sampai hijau.

## 3. Siapkan VM
```bash
# di laptop, dari root repo
scp -r deploy backend/migrations azureuser@DOMAIN:~/

# di VM
sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile
sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER && exit   # login SSH lagi
```

Kalau package GHCR private, di VM: `docker login ghcr.io -u USERNAME_GITHUB` memakai token dengan scope `read:packages` saja.

## 4. Isi `.env`
```bash
cd ~/deploy && cp .env.example .env && chmod 600 .env && nano .env
```

## 5. Migrasi database (sekali, database masih kosong)
```bash
cd ~/deploy
DB=$(grep '^DATABASE_URL=' .env | cut -d= -f2-)
for f in ~/migrations/*.sql; do
  echo "== $f"
  docker run --rm -i postgres:17-alpine psql "$DB" -v ON_ERROR_STOP=1 -1 < "$f" || break
done
```
Peringatan `there is already a transaction in progress` aman diabaikan. Migrasi baru di kemudian hari: jalankan **hanya file yang baru**.

## 6. Jalankan
```bash
docker compose up -d
curl https://DOMAIN/health
```

## 7. Buat superadmin (jangan pakai `cmd/seed`)
```bash
docker run --rm -it caddy:2-alpine caddy hash-password   # ketik password, salin hash-nya
docker run --rm -it postgres:17-alpine psql "$DB"
```
Di prompt psql (email huruf kecil, hash di antara kutip tunggal):
```sql
INSERT INTO web_users (id, name, email, password_hash, role)
VALUES (gen_random_uuid(), 'Superadmin', 'email@anda.com', 'HASH', 'superadmin');
```

## 8. APK tablet
**Backup data tablet dulu** (menu backup di aplikasi). Jangan uninstall aplikasi lama: datanya ikut terhapus.
```bash
cd mobile/apps/kasir
flutter build apk --release --dart-define=API_BASE_URL=https://DOMAIN
```

## Auto deploy (CI/CD)
Lakukan setelah langkah 1-7 berhasil. Di laptop:
```bash
ssh-keygen -t ed25519 -f ~/.ssh/pos_deploy -N '' -C github-deploy
ssh-copy-id -f -i ~/.ssh/pos_deploy.pub azureuser@DOMAIN
gh secret set DEPLOY_SSH_KEY < ~/.ssh/pos_deploy
ssh-keyscan DOMAIN | gh secret set DEPLOY_KNOWN_HOSTS
gh variable set DEPLOY_USER --body azureuser
gh variable set DEPLOY_HOST --body DOMAIN
```
Setelah itu setiap push ke `main` otomatis dites, di-build, lalu di-deploy. Selama `DEPLOY_HOST` kosong, tahap deploy dilewati.

Migrasi database **tidak** dijalankan otomatis: jalankan file baru (langkah 5) sebelum merge kode yang membutuhkannya.

## Backup (rutin, minimal mingguan)
```bash
# di VM
cd ~/deploy
DB=$(grep '^DATABASE_URL=' .env | cut -d= -f2-)
docker run --rm postgres:17-alpine pg_dump "$DB" -Fc > ~/db-$(date +%F).dump
docker compose cp api:/app/uploads ~/uploads-$(date +%F)
# di laptop
scp -r 'azureuser@DOMAIN:~/db-*.dump' 'azureuser@DOMAIN:~/uploads-*' ~/backup-pos/
```
Simpan juga salinan `.env` di tempat aman.

## Biaya
Cek **Cost Management → Cost analysis** 2–3 hari setelah deploy, lalu tiap bulan. Kalau kredit habis atau masa student berakhir, server bisa dinonaktifkan.
