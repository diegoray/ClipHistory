#!/usr/bin/env bash
# Membuat dist/ClipHistory-<versi>.dmg untuk dibagikan ke orang lain.
# Isi DMG: ClipHistory.app (universal: Apple Silicon + Intel),
# shortcut ke folder Applications, dan panduan instal.
#
#   ./scripts/make-dmg.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$ROOT/Resources/Info.plist")"
DMG="$ROOT/dist/ClipHistory-$VERSION.dmg"
STAGE="$ROOT/build/dmg"

UNIVERSAL=1 "$ROOT/scripts/build-app.sh"

rm -rf "$STAGE"
mkdir -p "$STAGE" "$ROOT/dist"
cp -R "$ROOT/build/ClipHistory.app" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
cp "$ROOT/Resources/DMG/"*.txt "$STAGE/"

rm -f "$DMG"
hdiutil create \
    -volname "ClipHistory $VERSION" \
    -srcfolder "$STAGE" \
    -fs HFS+ \
    -format UDZO \
    -imagekey zlib-level=9 \
    "$DMG" >/dev/null

# Tanda tangani DMG dengan sertifikat yang sama dengan app (jika ada).
if security find-certificate -c "ClipHistory Dev" >/dev/null 2>&1; then
    codesign --force --sign "ClipHistory Dev" "$DMG"
fi

rm -rf "$STAGE"
echo "Selesai: $DMG ($(du -h "$DMG" | cut -f1))"
