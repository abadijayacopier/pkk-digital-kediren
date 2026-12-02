#!/usr/bin/env bash
set -euo pipefail

# Skrip build lokal APK split-ABI + pembuatan version.json & SHA-256
# Pemakaian:
#   ./scripts/build_release_apk.sh 1.0.1 2 "Perbaikan grafik dashboard" false

VERSION="${1:-1.0.0}"
BUILD_NUMBER="${2:-1}"
RELEASE_NOTES="${3:-Pembaruan aplikasi PKK Digital Desa Kediren.}"
FORCE_UPDATE="${4:-false}"
REPO="${GITHUB_REPO:-abadijayacopier/pkk-digital-kediren}"
TAG="v${VERSION#v}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/flutter_app"
OUT_DIR="$APP_DIR/build-release/$TAG"

echo "==> Membangun PKK Digital $TAG (Build $BUILD_NUMBER)..."
cd "$APP_DIR"
flutter pub get
flutter analyze
flutter test
flutter build apk --release \
  --build-name="$VERSION" \
  --build-number="$BUILD_NUMBER"
flutter build apk --release --split-per-abi \
  --build-name="$VERSION" \
  --build-number="$BUILD_NUMBER"

mkdir -p "$OUT_DIR"
UNIV_NAME="pkk-digital-${TAG}-universal.apk"
ARM64_NAME="pkk-digital-${TAG}-arm64-v8a.apk"
ARM32_NAME="pkk-digital-${TAG}-armeabi-v7a.apk"

cp "build/app/outputs/flutter-apk/app-release.apk" "$OUT_DIR/$UNIV_NAME"
cp "build/app/outputs/flutter-apk/app-arm64-v8a-release.apk" "$OUT_DIR/$ARM64_NAME"
cp "build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk" "$OUT_DIR/$ARM32_NAME"

UNIV_SHA=$(sha256sum "$OUT_DIR/$UNIV_NAME" | awk '{print $1}')
ARM64_SHA=$(sha256sum "$OUT_DIR/$ARM64_NAME" | awk '{print $1}')
ARM32_SHA=$(sha256sum "$OUT_DIR/$ARM32_NAME" | awk '{print $1}')
UNIV_SIZE=$(stat -c%s "$OUT_DIR/$UNIV_NAME" 2>/dev/null || stat -f%z "$OUT_DIR/$UNIV_NAME")
ARM64_SIZE=$(stat -c%s "$OUT_DIR/$ARM64_NAME" 2>/dev/null || stat -f%z "$OUT_DIR/$ARM64_NAME")
ARM32_SIZE=$(stat -c%s "$OUT_DIR/$ARM32_NAME" 2>/dev/null || stat -f%z "$OUT_DIR/$ARM32_NAME")

python3 - <<PY
import json, datetime
base = "https://github.com/${REPO}/releases/download/${TAG}"
data = {
    "version": "${VERSION}",
    "build_number": int("${BUILD_NUMBER}"),
    "force_update": "${FORCE_UPDATE}".lower() == "true",
    "release_date": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "release_notes": """${RELEASE_NOTES}""".strip(),
    "apks": {
        "universal": {
            "file_name": "${UNIV_NAME}",
            "url": f"{base}/${UNIV_NAME}",
            "sha256": "${UNIV_SHA}",
            "size": int("${UNIV_SIZE}"),
        },
        "arm64-v8a": {
            "file_name": "${ARM64_NAME}",
            "url": f"{base}/${ARM64_NAME}",
            "sha256": "${ARM64_SHA}",
            "size": int("${ARM64_SIZE}"),
        },
        "armeabi-v7a": {
            "file_name": "${ARM32_NAME}",
            "url": f"{base}/${ARM32_NAME}",
            "sha256": "${ARM32_SHA}",
            "size": int("${ARM32_SIZE}"),
        },
    },
}
with open("${OUT_DIR}/version.json", "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
PY

echo ""
echo "==> Selesai! File rilis tersedia di: $OUT_DIR"
ls -lh "$OUT_DIR"
echo ""
echo "Untuk menerbitkan ke GitHub Releases secara manual lewat gh CLI:"
echo "  gh release create $TAG $OUT_DIR/version.json $OUT_DIR/*.apk --title \"PKK Digital Kediren $TAG\" --notes \"$RELEASE_NOTES\""
