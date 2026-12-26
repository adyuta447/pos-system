#!/bin/sh
# Backup harian database dan upload; simpan 7 hari.
set -eu
cd "$(dirname "$0")"
mkdir -p ~/backups
d=$(date +%F)
docker compose exec -T db pg_dump -U pos -Fc pos_umkm > ~/backups/db-$d.tmp
mv ~/backups/db-$d.tmp ~/backups/db-$d.dump
docker compose exec -T api tar -C /app -czf - uploads > ~/backups/uploads-$d.tar.gz
find ~/backups -type f -mtime +7 -delete
