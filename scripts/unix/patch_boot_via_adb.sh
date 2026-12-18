#!/usr/bin/env bash
# Headless boot.img patching via ADB using Magisk's own boot_patch.sh + magiskboot
# directly on the arm64 RMX3430 (no GUI taps needed inside the Magisk app).
#
# Usage:
#   ./patch_boot_via_adb.sh <boot.img> <Magisk.apk> [output.img]
#
# Defaults (if omitted):
#   boot.img   -> ../../backup/boot.img
#   Magisk.apk -> ../../tools/Magisk.apk (download from https://github.com/topjohnwu/Magisk/releases)
#   output.img -> ../../images/magisk_patched.img
#
# Optional: set ANDROID_SERIAL=<usb_serial_or_ip:5555> if multiple devices are attached.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

BOOT_IMG="${1:-$REPO_DIR/backup/boot.img}"
MAGISK_APK="${2:-$REPO_DIR/tools/Magisk.apk}"
OUT_IMG="${3:-$REPO_DIR/images/magisk_patched.img}"

for cmd in adb unzip python3; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "[ERROR] Missing required command: $cmd"; exit 1; }
done
if [[ ! -f "$BOOT_IMG" ]]; then
  echo "[ERROR] boot.img not found: $BOOT_IMG"
  echo "        Pass the stock boot.img dumped by 02_backup_critical.bat."
  exit 1
fi
if [[ ! -f "$MAGISK_APK" ]]; then
  echo "[ERROR] Magisk APK not found: $MAGISK_APK"
  echo "        Download the latest official release from https://github.com/topjohnwu/Magisk/releases"
  exit 1
fi

echo "=== Target ADB device ==="
adb get-state >/dev/null
adb shell 'echo "Build : $(getprop ro.build.display.id) | Android $(getprop ro.build.version.release) | ABI $(getprop ro.product.cpu.abi) | $(uname -r)"'

ABI="$(adb shell getprop ro.product.cpu.abi | tr -d '\r')"
if [[ "$ABI" != "arm64-v8a" ]]; then
  echo "[ERROR] Expected arm64-v8a device, got: $ABI"
  exit 1
fi

TMP_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$TMP_DIR"
  adb shell "rm -rf /data/local/tmp/mp" >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "=== Installing $(basename "$MAGISK_APK") ==="
adb install -r "$MAGISK_APK"

echo "=== Extracting Magisk patcher binaries ==="
unzip -q "$MAGISK_APK" 'assets/boot_patch.sh' 'assets/util_functions.sh' \
  'lib/arm64-v8a/libmagiskboot.so' \
  'lib/arm64-v8a/libmagiskinit.so' \
  'lib/arm64-v8a/libmagisk.so' \
  'lib/arm64-v8a/libinit-ld.so' \
  -d "$TMP_DIR"

echo "=== Pushing boot.img and binaries to /data/local/tmp/mp ==="
adb shell "rm -rf /data/local/tmp/mp && mkdir -p /data/local/tmp/mp"
adb push -q "$BOOT_IMG" /data/local/tmp/mp/boot.img
adb push -q "$TMP_DIR/assets/boot_patch.sh" /data/local/tmp/mp/boot_patch.sh
adb push -q "$TMP_DIR/assets/util_functions.sh" /data/local/tmp/mp/util_functions.sh
adb push -q "$TMP_DIR/lib/arm64-v8a/libmagiskboot.so" /data/local/tmp/mp/magiskboot
adb push -q "$TMP_DIR/lib/arm64-v8a/libmagiskinit.so" /data/local/tmp/mp/magiskinit
adb push -q "$TMP_DIR/lib/arm64-v8a/libmagisk.so" /data/local/tmp/mp/magisk
adb push -q "$TMP_DIR/lib/arm64-v8a/libinit-ld.so" /data/local/tmp/mp/init-ld

echo "=== Patching boot.img on device (KEEPVERITY=true KEEPFORCEENCRYPT=true) ==="
adb shell "chmod 755 /data/local/tmp/mp/* && cd /data/local/tmp/mp && KEEPVERITY=true KEEPFORCEENCRYPT=true sh boot_patch.sh /data/local/tmp/mp/boot.img && ls -la /data/local/tmp/mp/new-boot.img"

mkdir -p "$(dirname "$OUT_IMG")"
echo "=== Pulling patched image to $OUT_IMG ==="
adb pull /data/local/tmp/mp/new-boot.img "$OUT_IMG"

python3 - "$OUT_IMG" <<'PY'
import hashlib, sys
p = sys.argv[1]
data = open(p, "rb").read()
magic = data[:8]
print(f"Patched file: {p}")
print(f"Size        : {len(data)} bytes")
print(f"Magic       : {magic!r}")
print(f"SHA-256     : {hashlib.sha256(data).hexdigest()}")
assert magic == b"ANDROID!", f"Bad magic: {magic!r}"
assert len(data) <= 33554432, f"Image larger than 32 MiB boot partition: {len(data)}"
PY

echo "=== DONE ==="
echo "Next: copy $OUT_IMG to Windows C:\\rmx3430\\magisk_patched.img and run scripts\\windows\\05_flash_magisk_boot.bat"
