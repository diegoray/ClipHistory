#!/usr/bin/env bash
# Membuat gambar panel & Pengaturan untuk README (docs/screenshots/),
# dari view asli app dengan contoh data. Riwayat Anda tidak ikut terbaca.
#
#   ./scripts/make-screenshots.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/docs/screenshots"

# App yang sudah di-sign, agar tampil dengan izin Accessibility aktif
# (tanpa banner peringatan).
"$ROOT/scripts/build-app.sh" debug >/dev/null
rm -rf "$OUT"
# Dibuka lewat `open` (instance baru, -n) agar macOS memeriksa izin milik
# ClipHistory sendiri, bukan milik Terminal yang menjalankan script ini.
open -n -W "$ROOT/build/ClipHistory.app" --args --render-screenshots "$OUT"
ls "$OUT"
