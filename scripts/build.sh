#!/usr/bin/env bash
# Build Pixel Downgrader v2: ndk-build (armeabi-v7a + arm64-v8a) + paket zip.
# Pakai: NDK_DIR=/path/to/android-ndk ./scripts/build.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NDK_DIR="${NDK_DIR:-$HOME/tools/android-ndk-r27c}"
STAGE="$ROOT/build/module"
ZIP="$ROOT/dist"

echo "==> membersihkan"
rm -rf "$ROOT/build/obj" "$ROOT/build/libs" "$STAGE" "$ZIP"
mkdir -p "$STAGE" "$ZIP"

echo "==> ndk-build"
(cd "$ROOT/jni" && "$NDK_DIR/ndk-build" NDK_PROJECT_PATH="$ROOT/build" \
  APP_BUILD_SCRIPT="$ROOT/jni/Android.mk" NDK_APPLICATION_MK="$ROOT/jni/Application.mk")

echo "==> menyiapkan tree modul"
cp -r "$ROOT/module.prop" "$ROOT/customize.sh" "$ROOT/service.sh" \
      "$ROOT/config.prop.default" "$ROOT/webroot" "$ROOT/pdwebui-cgi" "$STAGE/"
mkdir -p "$STAGE/lib"
for abi in armeabi-v7a arm64-v8a; do
  mkdir -p "$STAGE/lib/$abi"
  cp "$ROOT/build/libs/$abi/libpixel_down.so" "$STAGE/lib/$abi/"
done

echo "==> verifikasi ELF"
for f in "$STAGE"/lib/*/libpixel_down.so; do
  "$NDK_DIR/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-readelf" -h "$f" | grep -E 'Machine|Type:' | sed "s|^|$(basename $(dirname $f)): |"
done

echo "==> paket zip"
(cd "$STAGE" && zip -q -r -X "$ZIP/PixelDown-v1.0.0.zip" .)
ls -la "$ZIP"
sha256sum "$ZIP/PixelDown-v1.0.0.zip"
echo "==> selesai"
