#!/usr/bin/env bash
# Switch USB-connected RMX3430 into ADB-over-Wi-Fi (TCP port 5555) and connect.
# Note: Resets after phone reboot; plug in USB once and re-run after rebooting.
set -euo pipefail

PORT="${1:-5555}"
USB_SERIAL="$(adb devices | awk 'NR>1 && $2=="device" && $1 !~ /:/ {print $1; exit}')"

if [[ -z "$USB_SERIAL" ]]; then
  echo "[ERROR] No USB ADB device found."
  echo "        Connect phone via USB, unlock screen, switch USB mode to File Transfer (MTP), and retry."
  exit 1
fi

IP="$(adb -s "$USB_SERIAL" shell "ip -4 addr show wlan0 2>/dev/null" | awk '/inet / {sub(/\/.*/, "", $2); print $2; exit}' | tr -d '\r')"
if [[ -z "$IP" ]]; then
  echo "[ERROR] Could not detect wlan0 IPv4 address. Is Wi-Fi connected on the phone?"
  exit 1
fi

echo "[OK] USB device: $USB_SERIAL | Wi-Fi IP: $IP"
adb -s "$USB_SERIAL" tcpip "$PORT"
sleep 2
adb connect "${IP}:${PORT}"
adb devices -l
echo
echo "You can unplug USB now. Use: adb -s ${IP}:${PORT} shell"
