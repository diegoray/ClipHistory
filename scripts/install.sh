#!/usr/bin/env bash
# Build ClipHistory lalu instal ke /Applications dan jalankan.
#
#   ./scripts/install.sh
#
# Riwayat, pengaturan, dan izin Accessibility tetap terbawa
# (izin terikat ke sertifikat "ClipHistory Dev", bukan ke lokasi app).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILT="$ROOT/build/ClipHistory.app"
DEST="/Applications/ClipHistory.app"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

"$ROOT/scripts/build-app.sh"

# Tutup ClipHistory yang sedang berjalan (dari lokasi mana pun).
if pgrep -x ClipHistory >/dev/null; then
    osascript -e 'tell application id "local.cliphistory.app" to quit' >/dev/null 2>&1 || pkill -x ClipHistory || true
    for _ in $(seq 1 50); do pgrep -x ClipHistory >/dev/null || break; sleep 0.1; done
fi

# Pindahkan (bukan salin) agar hanya ada satu ClipHistory.app di Mac,
# sehingga macOS selalu membuka salinan di /Applications.
rm -rf "$DEST"
mv "$BUILT" "$DEST"
"$LSREGISTER" -u "$BUILT" >/dev/null 2>&1 || true
"$LSREGISTER" -f "$DEST" >/dev/null 2>&1 || true

open "$DEST"
echo "Terinstal: $DEST"
