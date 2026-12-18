@echo off
setlocal EnableExtensions
title RMX3430 - Step 04: Unlock Bootloader & Disable AVB (WIPES DATA!)

set "WORKDIR=C:\rmx3430"
set "PY=%WORKDIR%\venv\Scripts\python.exe"
set "LOG=%WORKDIR%\logs\04_unlock.log"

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

REM --- Safety guard: require backup + vbmeta_disabled.img before touching flash ---
for %%F in (
    "%WORKDIR%\backup\seccfg.bin"
    "%WORKDIR%\backup\nvram.bin"
    "%WORKDIR%\backup\nvdata.bin"
    "%WORKDIR%\backup\boot.img"
    "%WORKDIR%\backup\vbmeta.img"
    "%WORKDIR%\vbmeta_disabled.img"
) do (
    if not exist "%%~F" (
        echo [ERROR] Required file missing: %%~F
        echo         Run 02_backup_critical.bat and 03_make_vbmeta_disabled.bat first!
        pause
        exit /b 1
    )
)

echo ================================================================
echo  DANGER: THIS WILL PERMANENTLY ERASE ALL USER DATA ON THE PHONE!
echo  (apps, app clones, accounts, photos, internal storage)
echo ================================================================
echo  Actions:
echo    1. Erase metadata, userdata, md_udc  (required for FBE reset)
echo    2. Run: mtk.py da seccfg unlock      (unlock bootloader, SecCfgV4)
echo    3. Flash: vbmeta_disabled.img        (AVB/dm-verity flags = 0x03)
echo    4. Reset device
echo.
echo  Backup verified at: %WORKDIR%\backup\
echo ================================================================
set "CONFIRM="
set /p "CONFIRM=Type UNLOCK in capital letters to proceed (anything else cancels): "
if not "%CONFIRM%"=="UNLOCK" (
    echo Cancelled. Nothing was modified.
    pause
    exit /b 0
)

echo.
echo If phone is already in DA mode from Step 02, this runs immediately.
echo Otherwise: power OFF phone, hold Vol+ + Vol-, plug USB into PC.
echo.

cd /d "%WORKDIR%\mtkclient"
set "PATH=%WORKDIR%\mtkclient\mtkclient\Windows;%PATH%"

echo === [1/4] Erasing metadata,userdata,md_udc ===
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py e metadata,userdata,md_udc
if errorlevel 1 goto :fail

echo.
echo === [2/4] Unlocking seccfg ===
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py da seccfg unlock
if errorlevel 1 goto :fail

echo.
echo === [3/4] Writing vbmeta_disabled.img ===
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py w vbmeta "%WORKDIR%\vbmeta_disabled.img"
if errorlevel 1 goto :fail

echo.
echo === [4/4] Resetting device ===
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py reset
if errorlevel 1 goto :fail

echo.
echo ================================================================
echo  [SUCCESS] Bootloader unlocked and AVB disabled!
echo  1. Unplug the USB cable and power ON the phone.
echo  2. "Orange State" warning for 5 sec on boot is NORMAL.
echo  3. First boot after wipe takes ~1-2 minutes.
echo  4. Complete setup, enable USB Debugging, patch boot.img with Magisk,
echo     then run 05_flash_magisk_boot.bat.
echo  Log saved to: %LOG%
echo ================================================================
pause
exit /b 0

:fail
echo.
echo [ERROR] Command failed! Check the output above and %LOG%.
echo         Do NOT panic - your backup is in %WORKDIR%\backup\ and BROM stays accessible.
pause
exit /b 1
