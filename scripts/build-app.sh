#!/usr/bin/env bash
# Build ClipHistory lalu bungkus menjadi build/ClipHistory.app
#
#   ./scripts/build-app.sh          # release build (Mac ini saja)
#   ./scripts/build-app.sh debug    # debug build
#   UNIVERSAL=1 ./scripts/build-app.sh   # Apple Silicon + Intel (untuk dibagikan)
set -euo pipefail

CONFIG="${1:-release}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/ClipHistory.app"

cd "$ROOT"
if [ "${UNIVERSAL:-0}" = "1" ]; then
    # Build dua arsitektur terpisah lalu gabungkan (tidak butuh Xcode).
    for TRIPLE in arm64-apple-macosx14.0 x86_64-apple-macosx14.0; do
        swift build -c "$CONFIG" --triple "$TRIPLE"
    done
    BINARY="$ROOT/build/ClipHistory-universal"
    mkdir -p "$ROOT/build"
    lipo -create \
        "$ROOT/.build/arm64-apple-macosx/$CONFIG/ClipHistory" \
        "$ROOT/.build/x86_64-apple-macosx/$CONFIG/ClipHistory" \
        -output "$BINARY"
else
    swift build -c "$CONFIG"
    BINARY="$(swift build -c "$CONFIG" --show-bin-path)/ClipHistory"
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BINARY" "$APP/Contents/MacOS/ClipHistory"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

# Signing. Tanpa sertifikat (ad-hoc), macOS menganggap setiap build sebagai
# app baru, sehingga izin Accessibility harus diberikan ulang setelah build.
# Dengan sertifikat tetap ("ClipHistory Dev" di Keychain), izin bertahan.
# Bisa diganti: CODESIGN_IDENTITY="Nama Sertifikat" ./scripts/build-app.sh
DEFAULT_IDENTITY="ClipHistory Dev"
if [ -z "${CODESIGN_IDENTITY:-}" ] && security find-certificate -c "$DEFAULT_IDENTITY" >/dev/null 2>&1; then
    CODESIGN_IDENTITY="$DEFAULT_IDENTITY"
fi
IDENTITY="${CODESIGN_IDENTITY:--}"
codesign --force --sign "$IDENTITY" "$APP"
if [ "$IDENTITY" = "-" ]; then
    echo "Catatan: ad-hoc signing — izin Accessibility perlu diberikan ulang setelah build ini."
fi

echo "Selesai: $APP"
echo "Jalankan: open \"$APP\""
