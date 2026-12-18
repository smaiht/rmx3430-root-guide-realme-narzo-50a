#!/usr/bin/env python3
"""
Idempotently patch bkerler/mtkclient for RMX3430 on Windows 11 (incl. build 26200):
  1. Disable USE_USBDK fallback in usblib.py (_get_fallback_backend), because
     libusb_get_device_list() throws USBError("Other error") with UsbDk on Win11 26200.
  2. Ignore 0x0E8D:0x20FF in usb_ids.py, which is exposed as a HID charging interface
     on RMX3430 and causes continuous "Couldn't get device configuration" retries.

Usage:
  python apply_mtkclient_patches.py C:\\rmx3430\\mtkclient
"""
import sys
from pathlib import Path


def patch_file(path: Path, old: str, new: str, marker: str, label: str) -> None:
    if not path.is_file():
        raise FileNotFoundError(f"Missing target file: {path}")
    raw = path.read_bytes()
    eol = b"\r\n" if b"\r\n" in raw else b"\n"
    text = raw.decode("utf-8").replace("\r\n", "\n")

    if marker in text:
        print(f"[OK] {label}: already patched ({path})")
        return
    if old not in text:
        raise RuntimeError(
            f"[FAIL] {label}: expected snippet not found in {path}.\n"
            f"mtkclient version may differ; inspect manually using mtkclient_win11_26200.patch."
        )
    text = text.replace(old, new, 1)
    path.write_bytes(text.replace("\n", eol.decode("ascii")).encode("utf-8"))
    print(f"[PATCHED] {label}: {path}")


def main() -> int:
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} <path-to-mtkclient>")
        return 2

    root = Path(sys.argv[1]).resolve()
    patch_file(
        root / "mtkclient" / "Library" / "Connection" / "usblib.py",
        old="backend.lib.libusb_set_option(backend.ctx, 1)  # USE_USDK",
        new="return None  # disabled USE_USBDK on Win11 26200 (enumeration fails with USBError)",
        marker="disabled USE_USBDK on Win11 26200",
        label="Disable USE_USBDK fallback",
    )
    patch_file(
        root / "mtkclient" / "config" / "usb_ids.py",
        old="0x20FF: -1,  # MTK Preloader",
        new="# 0x20FF ignored (RMX3430 charging HID interface causes enumeration spam)",
        marker="0x20FF ignored",
        label="Ignore 0x0E8D:0x20FF HID",
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
