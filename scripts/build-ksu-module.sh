#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT_DIR:-$ROOT/out}"
STAGE="$OUT/miuicamera67-ksu"
ZIP="$OUT/MIUI-Camera-6.7-munch-KSU-alpha1.zip"
NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"

rm -rf "$STAGE"
mkdir -p "$STAGE" "$OUT"

cp "$ROOT/ksu-module/module.prop" "$STAGE/"
cp "$ROOT/ksu-module/customize.sh" "$STAGE/"
cp "$ROOT/ksu-module/README.md" "$STAGE/"

# Reassemble the split APK committed in the vendor source.
APK_DIR="$ROOT/proprietary/system/priv-app/MiuiCamera"
for part in 00 01 02 03 04; do
    test -s "$APK_DIR/MiuiCamera.apk.part$part" || {
        echo "Missing APK chunk: MiuiCamera.apk.part$part" >&2
        exit 1
    }
done
mkdir -p "$STAGE/system/priv-app/MiuiCamera/lib/arm64"
cat "$APK_DIR"/MiuiCamera.apk.part* > "$STAGE/system/priv-app/MiuiCamera/MiuiCamera.apk"
unzip -t "$STAGE/system/priv-app/MiuiCamera/MiuiCamera.apk" >/dev/null

# App JNI and Xiaomi post-processing userspace libraries only.
LIBDIR="$ROOT/proprietary/system/lib64"
mkdir -p "$STAGE/system/lib64"
for lib in \
    libcamera_algoup_jni.xiaomi.so \
    libcamera_mianode_jni.xiaomi.so \
    libmicampostproc_client.so \
    vendor.xiaomi.hardware.campostproc@1.0.so; do
    test -s "$LIBDIR/$lib" || { echo "Missing library: $lib" >&2; exit 1; }
    cp "$LIBDIR/$lib" "$STAGE/system/lib64/$lib"
done

# The vendor source adds this compatibility shim as a DT_NEEDED dependency.
if [ -z "$NDK" ]; then
    echo "Set ANDROID_NDK_HOME to Android NDK r27.2.12479018." >&2
    exit 1
fi
CLANG="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android29-clang"
test -x "$CLANG" || { echo "NDK clang not found: $CLANG" >&2; exit 1; }
"$CLANG" -shared -fPIC -nostdlib -Wl,--no-undefined \
    "$ROOT/shims/libgui_shim_miuicamera.c" \
    -o "$STAGE/system/lib64/libgui_shim_miuicamera.so"

# Keep the two JNI libraries visible in the app's nativeLibraryDir, as the ROM makefile does.
cp "$STAGE/system/lib64/libcamera_algoup_jni.xiaomi.so" "$STAGE/system/priv-app/MiuiCamera/lib/arm64/"
cp "$STAGE/system/lib64/libcamera_mianode_jni.xiaomi.so" "$STAGE/system/priv-app/MiuiCamera/lib/arm64/"

# Port the repository's app permission/config XMLs into their Android partition paths.
mkdir -p "$STAGE/system/etc/permissions" "$STAGE/system/etc/default-permissions" "$STAGE/system/etc/sysconfig"
cp "$ROOT/configs/permissions/"*.xml "$STAGE/system/etc/permissions/"
cp "$ROOT/configs/default-permissions/"*.xml "$STAGE/system/etc/default-permissions/"
cp "$ROOT/configs/sysconfig/"*.xml "$STAGE/system/etc/sysconfig/"

# Device-specific feature flags and camera filter assets.
mkdir -p "$STAGE/system/product/etc/device_features" "$STAGE/system/vendor/etc"
cp "$ROOT/proprietary/product/etc/device_features/munch.xml" "$STAGE/system/product/etc/device_features/"
cp "$ROOT/proprietary/vendor/etc/"*.png "$STAGE/system/vendor/etc/"

# Explicitly omit vendor camera provider/HAL binaries from this first pass.
(
    cd "$STAGE"
    zip -qr -y "$ZIP" .
)
sha256sum "$ZIP" > "$ZIP.sha256"
echo "Built: $ZIP"
echo "SHA256: $(cut -d' ' -f1 "$ZIP.sha256")"
