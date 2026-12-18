@echo off
setlocal EnableExtensions
title RMX3430 - Diagnostics (Drivers, USB, Python, UsbDk)

echo ================================================================
echo  RMX3430 Windows Diagnostics
echo ================================================================
echo  Session: %SESSIONNAME%   (MUST be "Console", NOT empty/Services!)
echo.

net session >nul 2>&1
if errorlevel 1 (
    echo  Admin  : NO  (Right-click -^> Run as administrator for mtkclient!)
) else (
    echo  Admin  : YES
)
echo.

echo --- [1] Windows Version ---
powershell -NoProfile -Command "[System.Environment]::OSVersion.VersionString"
echo.

echo --- [2] MediaTek / OPLUS / Android USB Devices (expected: Class=USBDevice for 0E8D:0003 and 22D9:0006) ---
powershell -NoProfile -Command "Get-PnpDevice | Where-Object { $_.InstanceId -match '0E8D|22D9|18D1' } | Format-Table Status,Class,FriendlyName,InstanceId -AutoSize"

echo --- [3] Installed libwdi / WinUSB Drivers ---
powershell -NoProfile -Command "pnputil /enum-drivers | Select-String -Context 1,4 -Pattern '0E8D|22D9|libwdi'"
echo.

echo --- [4] UsbDk Service Status (NOT needed / broken with libusb on Win11 26200) ---
powershell -NoProfile -Command "$s = Get-Service UsbDk -ErrorAction SilentlyContinue; if ($s) { $s | Format-Table Name,Status,StartType -AutoSize; Write-Host 'TIP: Safe to keep patched mtkclient, or uninstall UsbDk from Apps/Settings.' } else { Write-Host 'UsbDk is not installed (good).' }"
echo.

echo --- [5] Running python / zadig processes (stale ones can hold the USB handle!) ---
powershell -NoProfile -Command "Get-Process python*,zadig* -ErrorAction SilentlyContinue | Format-Table Id,SI,ProcessName,Path -AutoSize"

echo --- [6] mtkclient Patches Check ---
if exist "C:\rmx3430\mtkclient\mtkclient\Library\Connection\usblib.py" (
    findstr /N /C:"disabled USE_USBDK" "C:\rmx3430\mtkclient\mtkclient\Library\Connection\usblib.py" || echo [MISSING] usblib.py USE_USBDK patch!
    findstr /N /C:"0x20FF" "C:\rmx3430\mtkclient\mtkclient\config\usb_ids.py"
) else (
    echo C:\rmx3430\mtkclient not installed yet.
)

echo.
set "KILL="
set /p "KILL=Kill any running python.exe and zadig-2.9.exe processes now? [y/N]: "
if /I "%KILL%"=="y" (
    taskkill /F /IM python.exe 2>nul
    taskkill /F /IM zadig-2.9.exe 2>nul
    echo Done.
)

pause
exit /b 0
