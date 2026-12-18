# Realme Narzo 50A (RMX3430) — Bootloader Unlock & Root Guide (Windows 11 + ADB)

A reproducible, battle-tested toolkit and engineering write-up for unlocking the bootloader, disabling AVB/dm-verity, and rooting the **Realme Narzo 50A (`RMX3430`, MediaTek Helio G85 / MT6769)** on **Android 13** without Fastboot or Realme's Deep Testing APK.

It specifically documents and works around the real-world pitfalls encountered on **Windows 11 Build 26200** (broken `UsbDk`, `Session 0` WinUSB denial, `0E8D:20FF` HID spam) and explains why **Apple Silicon macOS** (and **UTM**) fail at the BROM exploit stage.

> **Disclaimer:** For use only on devices you own. Unlocking the bootloader voids your warranty and **permanently erases all user data** (`userdata` / `metadata` / `md_udc`). You are responsible for backing up your data and unique calibration partitions (`nvram`, `nvdata`, `persist`, `proinfo`, `seccfg`). No firmware binaries, device dumps, or third-party executables are bundled in this repository.

---

## Tested Target Profile

| Field | Value |
|---|---|
| Device | Realme Narzo 50A (`RMX3430`, `RED8AF`, `RMX3430RU`) |
| OS / Firmware | Android 13, `RMX3430216B1_11_F.24` |
| Kernel | `Linux 4.19.191+ #1 SMP PREEMPT Tue Oct 22 13:18:25 CST 2024 aarch64` (non-GKI) |
| `boot.img` header | `ANDROID!`, `HEADER_VER=2`, `OS_VERSION=12.0.0`, `OS_PATCH_LEVEL=2024-10`, `PAGESIZE=2048`, 32 MiB (`33,554,432` bytes) |
| SoC | MediaTek Helio G85 (`MT6768/MT6769 k68v1`), `HW code 0x707`, `subcode 0x8a00`, `HW Ver 0xca00`, `SW Ver 0x0` |
| Storage | 128 GB eMMC (`0x1d1f000000` bytes, 512-byte sectors; Boot1/Boot2 4 MiB, RPMB 16 MiB) |
| Security flags | `SBC=True`, `SLA=False`, `DAA=True`, `Cmd 0xC8 blocked=False`, `SecCfgV4` (SEJ AES-128-CBC HACC) |
| Fastboot | **Unavailable on Android 13** (`adb reboot bootloader` does not expose `fastboot devices`) |
| Root | [Magisk](https://github.com/topjohnwu/Magisk) v31.1 (`31.1:MAGISKSU`), `SELinux: Enforcing` |
| Flashing host | Windows 11 x64 Build `26200`, Python 3.12, WinUSB via [Zadig](https://zadig.akeo.ie/) 2.9 |
| Patching host | macOS / Linux with `adb` (headless `magiskboot` via [patch_boot_via_adb.sh](scripts/unix/patch_boot_via_adb.sh)), or directly inside the Magisk app |

---

## Repository Layout

```text
.
├── README.md
├── LICENSE
├── docs/
│   ├── gpt-layout.txt                         # Sanitized 46-partition GPT map (UUIDs stripped)
│   └── sample-logs.md                         # Redacted sample logs from a successful run
├── patches/
│   ├── mtkclient_win11_26200.patch            # Unified diff for bkerler/mtkclient v2.1.4 (f591dcf)
│   ├── apply_mtkclient_patches.py             # Idempotent Python patcher
│   ├── make_vbmeta_disabled.py                # Verifies boot/vbmeta headers and sets AVB2 flags = 0x03
│   └── mtk_run.py                             # Unbuffered live console + log file + exact exit code wrapper
└── scripts/
    ├── windows/                               # Run as Administrator from local Desktop (NOT over SSH!)
    │   ├── 00_setup_env.bat                   # Downloads pinned mtkclient, patches it, creates venv
    │   ├── 01_check_printgpt.bat              # Read-only connection & GPT check
    │   ├── 02_backup_critical.bat             # Backs up 17 critical partitions (~305.4 MiB) safely
    │   ├── 03_make_vbmeta_disabled.bat        # Generates C:\rmx3430\vbmeta_disabled.img
    │   ├── 04_unlock_and_disable_avb.bat      # WIPES userdata! seccfg unlock + vbmeta + reset
    │   ├── 05_flash_magisk_boot.bat           # Flashes magisk_patched.img to boot + reset (drag-and-drop supported)
    │   ├── 06_restore_stock_boot.bat          # Bootloop recovery: restores stock boot.img (keeps userdata)
    │   ├── 07_restore_full_stock_lock.bat     # Full stock restore + relock seccfg (WIPES userdata!)
    │   └── 99_diag_drivers_and_usb.bat        # Inspects Session/Admin/WinUSB/UsbDk/stale python.exe
    └── unix/                                  # macOS / Linux ADB helpers
        ├── patch_boot_via_adb.sh              # Headless boot.img patcher (no taps in Magisk UI)
        ├── enable_wifi_adb.sh                 # Switches ADB to TCP port 5555 over Wi-Fi
        └── check_root.sh                      # Verifies su, Magisk version, SELinux, and boot state
```

---

## USB VID:PID Reference

| VID:PID | Mode | Action |
|---|---|---|
| `0E8D:0003` | **MediaTek BROM** (`Target config: 0xe5`) | Bind **`WinUSB`** with Zadig (`USBDevice` class) |
| `22D9:0006` | **OPLUS Preloader** (`Target config: 0x5`) | Bind **`WinUSB`** with Zadig (`USBDevice` class) |
| `0E8D:20FF` | **Charging HID** (not a flashable Preloader) | **Ignore** in `mtkclient/config/usb_ids.py` |
| `22D9:2048` | Normal Android USB | Switch USB mode to **File Transfer (MTP)** for ADB |

---

## Required Third-Party Downloads (Not Bundled)

1. **Python 3.10–3.13 (tested with 3.12)** — [python.org/downloads/windows](https://www.python.org/downloads/windows/) (use the official installer with *Add python.exe to PATH*, **not** the Microsoft Store stub).
2. **Zadig (tested with 2.9)** — [github.com/pbatard/libwdi/releases](https://github.com/pbatard/libwdi/releases) (or [zadig.akeo.ie](https://zadig.akeo.ie/)).
3. **Magisk APK (tested with v31.1)** — [github.com/topjohnwu/Magisk/releases](https://github.com/topjohnwu/Magisk/releases).
4. **mtkclient v2.1.4** — downloaded automatically by `00_setup_env.bat` at pinned commit [`f591dcf`](https://github.com/bkerler/mtkclient/tree/f591dcffa90684ea6e6973c373dd06a8a0a5c640) (built-in Windows `curl.exe` + `tar.exe`, so `git` is not required on Windows).
5. **Android Platform Tools (`adb`)** — for the optional Unix patching/verification scripts (`brew install android-platform-tools` on macOS).

*(Note: Bare-metal Linux also works directly with `bkerler/mtkclient` and its `udev` rules without needing Zadig or the Windows patches.)*

---

## Step-by-Step Guide

### Phase 1 — Windows One-Time Setup

1. Clone or download this repository into a path without spaces or non-ASCII characters (e.g. `C:\rmx3430-root-guide`).
2. **Do NOT install `UsbDk`** on Windows 11 Build 26200 (see [Pitfall #3](#pitfalls--troubleshooting)).
3. Right-click **`scripts\windows\00_setup_env.bat`** → **Run as administrator**.  
   This downloads `mtkclient` (`f591dcf`) into `C:\rmx3430\mtkclient`, applies both patches from [patches/mtkclient_win11_26200.patch](patches/mtkclient_win11_26200.patch), creates `C:\rmx3430\venv`, installs `pyusb pycryptodome pycryptodomex colorama pyserial`, and checks the bundled `libusb-1.0.dll`.
4. Open **Zadig** and pre-register **both** WinUSB drivers (no need to race the 3-second BROM window):
   - **`Device` → `Create New Device`**:
     - Name: `MediaTek BROM`
     - USB ID: `0E8D` | `0003` *(leave the 3rd box blank)*
     - Driver: **`WinUSB`** → click **`Install Driver`**
   - **`Device` → `Create New Device`**:
     - Name: `OPLUS Preloader`
     - USB ID: `22D9` | `0006` *(leave the 3rd box blank)*
     - Driver: **`WinUSB`** → click **`Install Driver`**
5. **Close Zadig** before running `mtkclient`.

### Phase 2 — Verify, Backup & Unlock (Windows, Local Desktop, Administrator)

Always run `.bat` scripts **locally on the Windows Desktop** (`SESSIONNAME=Console`), right-click → **Run as administrator** — **never over SSH**.

1. **`01_check_printgpt.bat`** *(read-only)*  
   Start the script first, then: power the phone completely **OFF**, unplug USB, wait 3 seconds, hold **`Vol+` + `Vol-`** (do **not** press `Power`), and plug the USB cable in (~4–5 s). Wait for `GPT Table`. **Keep the cable plugged in** — subsequent commands reuse the active DA session immediately.
2. **`02_backup_critical.bat`**  
   Dumps 17 critical partitions (`320,200,704` bytes / `305.37 MiB`) into `C:\rmx3430\backup\` and verifies every file is present and non-empty. *(If `backup\seccfg.bin` already exists, it automatically writes to a timestamped `backup_YYYYMMDD_HHMMSS` folder so your original locked backup is never overwritten.)*  
   **Copy `C:\rmx3430\backup\` to a second safe location before continuing.**
3. **`03_make_vbmeta_disabled.bat`**  
   Validates `boot.img` (`ANDROID!`) and `vbmeta.img` (`AVB0`), and writes `C:\rmx3430\vbmeta_disabled.img` with AVB2 `flags` (big-endian `uint32` at offset `0x78`, i.e. byte `0x7B`) updated to `0x03` (`HASHTREE_DISABLED | VERIFICATION_DISABLED`).
4. **`04_unlock_and_disable_avb.bat`**  
   Type **`UNLOCK`** in uppercase to confirm (**erases all user data**). Runs:
   - `mtk.py e metadata,userdata,md_udc`
   - `mtk.py da seccfg unlock` (`SecCfgV4`)
   - `mtk.py w vbmeta C:\rmx3430\vbmeta_disabled.img`
   - `mtk.py reset`
5. Unplug the cable and power on. An *"Orange State: Your device has been unlocked"* screen for ~5 seconds is normal. First boot after wipe takes ~1–2 minutes.

### Phase 3 — Patch `boot.img` with Magisk

#### Option A: Headless via ADB (macOS / Linux — zero taps in Magisk)
1. Finish Android setup and enable **USB Debugging** (*Settings → About phone → Version → tap Build number 7× → Additional settings → Developer options → USB debugging*).
2. Connect the phone to your Mac/Linux machine, switch USB mode to **File Transfer**, and authorize the ADB prompt.
3. Run:
   ```bash
   ./scripts/unix/patch_boot_via_adb.sh /path/to/backup/boot.img /path/to/Magisk-v31.1.apk /path/to/magisk_patched.img
   ```
   This installs Magisk, pushes `boot_patch.sh` + `arm64-v8a` `magiskboot` binaries to `/data/local/tmp/mp`, patches with `KEEPVERITY=true KEEPFORCEENCRYPT=true`, pulls `magisk_patched.img`, checks the `ANDROID!` header and 32 MiB limit, and cleans up `/data/local/tmp/mp`.

#### Option B: Directly on the phone (no Mac/Linux needed)
1. Install the official Magisk APK on the phone and copy `C:\rmx3430\backup\boot.img` to the phone's `Download` folder.
2. Open Magisk → **Install** → **Select and Patch a File** → pick `boot.img` → copy the resulting `Download/magisk_patched-*.img` back to `C:\rmx3430\magisk_patched.img`.

### Phase 4 — Flash Root & Verify

1. Copy `magisk_patched.img` to `C:\rmx3430\magisk_patched.img` on Windows.
2. Run **`scripts\windows\05_flash_magisk_boot.bat`** as Administrator *(or drag-and-drop any `magisk_patched.img` onto it)*.
3. Power off the phone, hold **`Vol+` + `Vol-`**, plug into Windows (~4–5 s). Ignore the expected `0x1d18` crash message — wait for `[SUCCESS] ROOT FLASHED!`.
4. Unplug USB and power on.
5. Open **Magisk** → accept **Additional Setup** (triggers one reboot).
6. Open **Magisk → Superuser** → toggle **`Shell`** ON (required for `adb shell su`).
7. Verify (and optionally switch ADB to Wi-Fi):
   ```bash
   ./scripts/unix/enable_wifi_adb.sh
   ./scripts/unix/check_root.sh <phone-ip>:5555
   ```
   Expected output: `uid=0(root) gid=0(root) groups=0(root) context=u:r:magisk:s0` and `STATUS : ROOT OK`.

---

## Pitfalls & Troubleshooting

1. **Apple Silicon macOS fails at `Kamakiri Run` (`[Errno 13] Access denied`).**  
   Running `mtk.py --serialport --debugmode printgpt` on macOS detects BROM (`HW code: 0x707`), but `AppleUSBCDCACMData` holds an exclusive lock on the USB interface under SIP, causing `libusb` control transfers to fail even under `sudo` (and without `--serialport`, `mtkclient` hits `Handshake failed` / `'NoneType' object has no attribute 'bInterfaceClass'`). The macOS *"Allow accessory to connect?"* prompt also eats the ~3-second BROM window.
2. **UTM on macOS hits the same wall.**  
   UTM's QEMU USB redirection uses user-space `libusb`/SPICE, so it inherits the same `AppleUSBCDC` capture limitation. Only hypervisors with native `IOUSBHost` device capture (VMware Fusion / Parallels) — or a physical Windows/Linux host — work reliably.
3. **`UsbDk` is broken on Windows 11 Build 26200.**  
   Even after rebooting (when `UsbDkController.exe -n` lists devices), `libusb_get_device_list()` with `USE_USBDK` (option `1`) fails with `USBError: [Errno None] Other error`. Upstream `mtkclient` commented out `USE_USBDK` in `UsbClass.__init__` (`usblib.py:147`), **but left it enabled in `_get_fallback_backend()` (`usblib.py:325`)**. On any transient error, `mtkclient` falls back to `USE_USBDK` and loops on `USB enumeration error`.  
   **Fix:** Skip `UsbDk`, use plain **WinUSB** via Zadig, and apply [patches/apply_mtkclient_patches.py](patches/apply_mtkclient_patches.py).
4. **Running over OpenSSH for Windows (`Session 0`) fails with `Access denied [5]`.**  
   WinUSB rejects `winusbx_open` (`[5]`) from non-interactive `Session 0`, even when running as Administrator. Dropped SSH commands also leave zombie `python.exe` processes holding the USB handle (and an open Zadig window can interfere too).  
   **Fix:** Run all `.bat` files locally on the Windows Desktop (`SESSIONNAME=Console`) as Administrator. Use `99_diag_drivers_and_usb.bat` to spot and kill stale `python.exe` / `zadig` processes.
5. **`0E8D:20FF` spams `Couldn't get device configuration`.**  
   In charging mode, RMX3430 enumerates `0E8D:20FF` as a `HIDClass` device. `mtkclient/config/usb_ids.py` treats it as a Preloader and retries it endlessly.  
   **Fix:** Comment out `0x20FF` in `usb_ids.py` (handled automatically by `00_setup_env.bat`).
6. **`upload_data failed with error: Unknown: 0x1d18` is normal.**  
   The phone often enumerates first as `OPLUS Preloader` (`22D9:0006`, `Target config: 0x5`). `mtkclient` intentionally crashes it into `BROM` (`0E8D:0003`, `Target config: 0xe5`) — producing `0x1d18` — then reconnects and runs `kamakiri` (`mt6768_payload.bin`). This is why **both** `0E8D:0003` and `22D9:0006` need WinUSB. See [docs/sample-logs.md](docs/sample-logs.md).
7. **Stuck in BROM with a black screen (`Handshake failed` forever).**  
   If `mtkclient` is killed *after* `Disabling Watchdog...`, the phone looks powered off but stays stuck in the old BROM session rejecting new handshakes.  
   **Fix:** Unplug USB, hold **`Power` + `Vol+`** (or all 3 buttons) for **12–15 seconds** until vibration / Realme logo appears, then power off normally.
8. **Booting into Recovery instead of BROM.**  
   Never press `Power` when plugging in, and always start the `.bat` *before* connecting the phone. Hold `Vol+` + `Vol-` firmly, plug USB in, wait 4–5 seconds.
9. **`mtkclient` v2.1.4 `argparse` quirk.**  
   `--serialport` uses `nargs='?'` and greedily consumes the subcommand (`printgpt`). Also, `--vid`/`--pid` passed before a subcommand are reset to `None` because subparsers inherit `parents=[base]` (and passing them after the subcommand hits a `dict` iteration bug in `mtk_class.py:156`). All scripts here simply invoke `mtk.py <cmd>`.
10. **DA session persistence.**  
    Once DA Extensions load (`0x4fff0000`), keep the USB cable plugged in — consecutive `mtk.py` calls execute immediately without re-entering BROM until `mtk.py reset` is run.
11. **Unexpected locale after factory wipe.**  
    On some regional builds, connecting to Wi-Fi during initial setup may switch the system language. Without root, `adb shell settings put system system_locales en-US` fails with `SecurityException: WRITE_SETTINGS`, but you can open the language picker directly:
    ```bash
    adb shell am start -a android.settings.LOCALE_SETTINGS
    ```
12. **ADB and `su` after reboot.**  
    USB defaults to charging-only after boot — unlock the screen and pick **File Transfer**. Wireless ADB (`tcpip 5555`) resets on reboot. `adb shell su` returns `Permission denied` until `Shell` is enabled inside Magisk → Superuser.

---

## Recovery, Relocking & OTA Updates

- **Bootloop after a Magisk module:**  
  Try `adb wait-for-device shell magisk --remove-modules && adb reboot`. If ADB isn't reachable, run **`06_restore_stock_boot.bat`** (keeps all user data). To break out of a bootloop into BROM, hold `Power + Vol+ + Vol-` for ~10–12 s until the screen goes black, then release `Power` while keeping `Vol+ + Vol-` held and connecting USB.
- **Full stock restore + relock bootloader:**  
  Only if the phone is still on the **exact matching firmware** and `super`/`recovery`/`dtbo` are untouched stock (Magisk alone does not modify them). Run **`07_restore_full_stock_lock.bat`** and type **`LOCK`**. This flashes stock `boot` + `vbmeta*`, wipes `userdata`, and restores your original locked `seccfg.bin`.
- **OTA updates:**  
  Do not install OTAs directly over patched `boot`/`vbmeta`. Restore stock `boot.img` first (`06_restore_stock_boot.bat`), apply the OTA, take a fresh backup (`02_backup_critical.bat`), rebuild `vbmeta_disabled.img` and `magisk_patched.img` from the new dump, and re-flash.

### Backed-Up Partitions (17 files — `320,200,704` bytes / `305.37 MiB`)

| File | Size (bytes) | Notes |
|---|---:|---|
| `boot.img` | `33,554,432` | Stock kernel + ramdisk |
| `vbmeta.img` | `8,388,608` | AVB2 header (original flags `0x0`) |
| `vbmeta_system.img` | `8,388,608` | AVB2 for system |
| `vbmeta_vendor.img` | `8,388,608` | AVB2 for vendor |
| `seccfg.bin` | `8,388,608` | Original locked state (`SecCfgV4`) — **device-specific** |
| `nvram.bin` | `67,108,864` | IMEI, MACs, RF calibration — **device-specific** |
| `nvdata.bin` | `67,108,864` | Runtime NVRAM — **device-specific** |
| `nvcfg.bin` | `33,554,432` | NVRAM config |
| `persist.bin` | `50,331,648` | Sensor calibration, DRM/Widevine — **device-specific** |
| `protect1.bin` | `8,388,608` | Protected MTK calibration |
| `protect2.bin` | `9,822,208` | Protected MTK calibration |
| `proinfo.bin` | `3,145,728` | Serial / board info — **device-specific** |
| `lk.img` / `lk2.img` | `5,242,880` × 2 | Little Kernel bootloader (primary & backup) |
| `oppo_custom.bin` | `1,048,576` | Regional flags |
| `misc.bin` / `para.bin` | `1,048,576` × 2 | Bootloader Control Block (BCB) |

---

## Credits & Upstream Projects

- [bkerler/mtkclient](https://github.com/bkerler/mtkclient) (GPL-3.0) — MediaTek BROM/Preloader flash & exploit client
- [topjohnwu/Magisk](https://github.com/topjohnwu/Magisk) (GPL-3.0) — root & `magiskboot`
- [pbatard/libwdi / Zadig](https://github.com/pbatard/libwdi) (LGPL-3.0 / GPL-3.0) — WinUSB driver installer
