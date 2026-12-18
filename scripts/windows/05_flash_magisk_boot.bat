@echo off
setlocal EnableExtensions
title RMX3430 - Step 05: Flash Magisk-Patched boot.img

for %%I in ("%~dp0..\..") do set "KITDIR=%%~fI"
set "WORKDIR=C:\rmx3430"
set "PY=%WORKDIR%\venv\Scripts\python.exe"
set "LOG=%WORKDIR%\logs\05_flash_root.log"

set "IMG=%~1"
if not defined IMG if exist "%WORKDIR%\magisk_patched.img" set "IMG=%WORKDIR%\magisk_patched.img"
if not defined IMG if exist "%KITDIR%\images\magisk_patched.img" set "IMG=%KITDIR%\images\magisk_patched.img"

net session >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Please right-click this file and choose "Run as administrator"!
    pause
    exit /b 1
)
if /I not "%SESSIONNAME%"=="Console" (
    echo [WARN] SESSIONNAME="%SESSIONNAME%". WinUSB fails over SSH ^(Session 0^)!
    echo        Launch this script directly on the Windows Desktop.
    echo.
)
if not exist "%PY%" (
    echo [ERROR] Missing %PY%. Run 00_setup_env.bat first!
    pause
    exit /b 1
)
if not exist "%WORKDIR%\mtk_run.py" (
    echo [ERROR] Missing %WORKDIR%\mtk_run.py. Run 00_setup_env.bat first!
    pause
    exit /b 1
)
if not defined IMG (
    echo [ERROR] magisk_patched.img not found!
    echo         Place it at %WORKDIR%\magisk_patched.img or drag-and-drop it onto this .bat.
    pause
    exit /b 1
)
if not exist "%IMG%" (
    echo [ERROR] File not found: %IMG%
    pause
    exit /b 1
)

REM --- Validate ANDROID! magic and partition size (32 MiB = 33554432 bytes on RMX3430) ---
"%PY%" -c "import sys,os; p=sys.argv[1]; sz=os.path.getsize(p); m=open(p,'rb').read(8); print(f'Image: {p}\nSize : {sz} bytes\nMagic: {m!r}'); assert m==b'ANDROID!', 'Bad boot image magic!'; sys.exit(2 if sz>33554432 else 0)" "%IMG%"
set "VRC=%ERRORLEVEL%"
if "%VRC%"=="1" (
    echo [ERROR] Invalid boot image header! Refusing to flash.
    pause
    exit /b 1
)
if "%VRC%"=="2" (
    echo [ERROR] Image exceeds boot partition size ^(33554432 bytes^)! Refusing to flash.
    pause
    exit /b 1
)

echo.
echo ================================================================
echo  Step 05: Flash Magisk-patched boot image (does NOT wipe data)
echo  IMPORTANT: Bootloader must ALREADY be unlocked ^(Step 04^) and
echo             the image must match the installed firmware version!
echo ================================================================
echo  1. Power OFF phone and unplug USB.
echo  2. Hold BOTH Vol+ and Vol-, plug USB into Windows PC (~4-5 sec).
echo  Note: "upload_data failed 0x1d18" before BROM reconnect is NORMAL.
echo ================================================================
echo.

cd /d "%WORKDIR%\mtkclient"
set "PATH=%WORKDIR%\mtkclient\mtkclient\Windows;%PATH%"

echo === [1/2] Flashing boot ===
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py w boot "%IMG%"
if errorlevel 1 goto :fail

echo.
echo === [2/2] Resetting device ===
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py reset
if errorlevel 1 goto :fail

echo.
echo ================================================================
echo  [SUCCESS] ROOT FLASHED!
echo  1. Unplug USB and power ON the phone.
echo  2. Open Magisk app -^> allow "Additional setup" reboot if prompted.
echo  3. In Magisk -^> Superuser, grant permission to Shell ^(for adb su^).
echo  Log saved to: %LOG%
echo ================================================================
pause
exit /b 0

:fail
echo.
echo [ERROR] Flashing failed! See %LOG%.
echo         If the phone bootloops, run 06_restore_stock_boot.bat.
pause
exit /b 1
