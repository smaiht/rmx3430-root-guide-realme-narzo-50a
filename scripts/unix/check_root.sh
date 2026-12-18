#!/usr/bin/env bash
# Verify RMX3430 firmware info and Magisk root status over ADB (USB or Wi-Fi).
# Usage: ./check_root.sh [serial_or_ip:port]
set -euo pipefail

TARGET="${1:-}"
ADB=(adb)
if [[ -n "$TARGET" ]]; then
  ADB=(adb -s "$TARGET")
fi

echo "=== Attached ADB devices ==="
adb devices -l
echo

echo "=== Device info ==="
"${ADB[@]}" shell '
  echo "Model    : $(getprop ro.product.model) ($(getprop ro.product.name) / $(getprop ro.product.device))"
  echo "Build    : $(getprop ro.build.display.id)"
  echo "Android  : $(getprop ro.build.version.release) (patch $(getprop ro.build.version.security_patch))"
  echo "Kernel   : $(uname -a)"
  echo "Locale   : $(getprop persist.sys.locale) / $(getprop ro.product.locale)"
  echo "BootState: verifiedbootstate=$(getprop ro.boot.verifiedbootstate) flash.locked=$(getprop ro.boot.flash.locked) vbmeta=$(getprop ro.boot.vbmeta.device_state)"
  echo "Wi-Fi IP : $(ip -4 addr show wlan0 2>/dev/null | awk "/inet / {print \$2; exit}")"
'

echo
echo "=== Root check ==="
"${ADB[@]}" shell '
  echo "which su : $(which su 2>&1 || true)"
  echo "su -v    : $(su -v 2>&1 || true)"
  if su -c "id" >/dev/null 2>&1; then
    echo "su id    : $(su -c id)"
    echo "SELinux  : $(su -c getenforce)"
    echo "Magisk   : $(su -c "magisk -v; magisk -V" | tr "\n" " ")"
    echo "STATUS   : ROOT OK"
  else
    echo "su id    : $(su -c id 2>&1 || true)"
    echo "STATUS   : NOT GRANTED (open Magisk -> Superuser -> enable Shell)"
    exit 1
  fi
'
