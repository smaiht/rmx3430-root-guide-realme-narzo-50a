#!/usr/bin/env python3
"""
Validate stock vbmeta.img (and optionally boot.img) and generate vbmeta_disabled.img
with AVB2 flags = orig_flags | 0x03 at big-endian uint32 offset 0x78 (byte 0x7B):
  - 0x01: AVB_VBMETA_IMAGE_FLAGS_HASHTREE_DISABLED
  - 0x02: AVB_VBMETA_IMAGE_FLAGS_VERIFICATION_DISABLED

Usage:
  python make_vbmeta_disabled.py <vbmeta.img> <vbmeta_disabled.img> [boot.img]
"""
import hashlib
import struct
import sys
from pathlib import Path


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def main() -> int:
    if len(sys.argv) not in (3, 4):
        print(f"Usage: {sys.argv[0]} <vbmeta.img> <vbmeta_disabled.img> [boot.img]")
        return 2

    vbmeta_in = Path(sys.argv[1])
    vbmeta_out = Path(sys.argv[2])

    if not vbmeta_in.is_file():
        print(f"[ERROR] Missing vbmeta input: {vbmeta_in}")
        return 1

    data = bytearray(vbmeta_in.read_bytes())
    if len(data) < 0x100 or bytes(data[:4]) != b"AVB0":
        print(f"[ERROR] Invalid vbmeta magic in {vbmeta_in}: {bytes(data[:4])!r}")
        return 1

    orig_flags = struct.unpack_from(">I", data, 0x78)[0]
    new_flags = orig_flags | 0x03
    struct.pack_into(">I", data, 0x78, new_flags)

    vbmeta_out.parent.mkdir(parents=True, exist_ok=True)
    vbmeta_out.write_bytes(data)

    print(f"vbmeta input : {vbmeta_in} ({len(data)} bytes)")
    print(f"  magic      : {bytes(data[:4])!r}")
    print(f"  orig flags : 0x{orig_flags:08x}")
    print(f"  new flags  : 0x{new_flags:08x}")
    print(f"  out file   : {vbmeta_out}")
    print(f"  out sha256 : {sha256(bytes(data))}")

    if len(sys.argv) == 4:
        boot_in = Path(sys.argv[3])
        if not boot_in.is_file():
            print(f"[WARN] boot.img not found: {boot_in}")
        else:
            b = boot_in.read_bytes()
            magic = b[:8]
            print(f"boot check   : {boot_in} ({len(b)} bytes) magic={magic!r} sha256={sha256(b)}")
            if magic != b"ANDROID!":
                print("[ERROR] Unexpected boot.img magic (expected b'ANDROID!')")
                return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
