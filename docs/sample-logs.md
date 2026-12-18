# Redacted Sample Logs (Expected Output)

These snippets are taken from a verified run on a **Realme Narzo 50A (RMX3430, Android 13 `RMX3430216B1_11_F.24`)** using `bkerler/mtkclient` v2.1.4 (`f591dcf`) on **Windows 11 x64 Build 26200** with WinUSB drivers.  
All device-unique hardware identifiers (`ME_ID`, `SOC_ID`, `EMMC CID`) are redacted.

## 1. Preloader → Expected `0x1d18` Crash → BROM → Kamakiri → DA Extensions

```text
Port - Device detected :)
Preloader - Detected regular mode !
Preloader - 	CPU:			MT6768/MT6769(Helio P65/G85 k68v1)
Preloader - 	HW code:		0x707
Preloader - 	Target config:		0x5
Preloader - 	SBC enabled:		True
Preloader - 	SLA enabled:		False
Preloader - 	DAA enabled:		True
Preloader - 	Cmd 0xC8 blocked:	False
Preloader - 	ME_ID:			<REDACTED>
Preloader - 	SOC_ID:			<REDACTED>
Mtk - We're not in bootrom, trying to crash da...
Exploitation - Crashing da...
Preloader - [LIB]: upload_data failed with error: Unknown: 0x1d18
Preloader - [LIB]: Error on uploading da data
Preloader - Status: Waiting for PreLoader VCOM, please reconnect mobile/iot device to brom mode
Port - Device detected :)
Preloader - 	HW code:		0x707
Preloader - 	Target config:		0xe5
Preloader - BROM mode detected.
Preloader - 	HW subcode:		0x8a00
Preloader - 	HW Ver:			0xca00
Preloader - 	SW Ver:			0x0
Preloader - 	ME_ID:			<REDACTED>
Preloader - 	SOC_ID:			<REDACTED>
Preloader - [LIB]: Auth file is required. Use --auth option.
PLTools - Loading payload from mt6768_payload.bin, 0x264 bytes
Exploitation - Kamakiri Run
Exploitation - Done sending payload...
DaHandler - Device was protected. Successfully bypassed security.
DAXFlash - Uploading xflash stage 1 from MTK_DA_V5.bin
XFlashExt - Patching da1 ...
XFlashExt - Patching da2 ...
DAXFlash - DRAM setup passed.
DAXFlash - Successfully uploaded stage 2
DAXFlash - EMMC ID:         G1J9S9
DAXFlash - EMMC CID:        <REDACTED>
DAXFlash - EMMC USER Size:  0x1d1f000000
DAXFlash - DA Extensions successfully added at 0x4fff0000
Main - Handling da commands ...
```

## 2. Bootloader Unlock + AVB Disable (`04_unlock_and_disable_avb.bat`)

Notice how subsequent commands reuse the active DA session directly (`Main - Handling da commands ...`) without re-entering BROM until `reset` is sent:

```text
=== [1/4] Erasing metadata,userdata,md_udc ===
Main - Handling da commands ...
Formatted sector 816400 with sector count 65536.
Formatted sector 22773760 with sector count 221390784.
Formatted sector 770112 with sector count 46288.
All partitions formatted.

=== [2/4] Unlocking seccfg ===
Main - Handling da commands ...
XFlashExt - Detected V4 Lockstate
Sej - AES128 CBC - HACC init
...
SecCfgV4 - hwtype found: V4
Done |██████████| 100.0% Write: (0x200/0x200)
DaHandler - Successfully wrote seccfg.

=== [3/4] Writing vbmeta_disabled.img ===
Wrote C:\rmx3430\vbmeta_disabled.img to sector 720960 with sector count 16384.

=== [4/4] Resetting device ===
Reset command was sent. Disconnect usb cable to power off.
```

## 3. Flashing Magisk-Patched `boot.img` (`05_flash_magisk_boot.bat`)

```text
Wrote C:\rmx3430\magisk_patched.img to sector 1851392 with sector count 65536.
Reset command was sent. Disconnect usb cable to power off.
```

## 4. Verifying Root over ADB (`check_root.sh`)

```text
su -v    : 31.1:MAGISKSU
su id    : uid=0(root) gid=0(root) groups=0(root) context=u:r:magisk:s0
SELinux  : Enforcing
STATUS   : ROOT OK
```
