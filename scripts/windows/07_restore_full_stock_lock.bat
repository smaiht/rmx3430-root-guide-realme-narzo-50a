@echo off
setlocal EnableExtensions
title RMX3430 - Step 07: Full Stock Restore + Relock Bootloader (WIPES DATA!)

set "WORKDIR=C:\rmx3430"
set "BDIR=%WORKDIR%\backup"
set "PY=%WORKDIR%\venv\Scripts\python.exe"
set "LOG=%WORKDIR%\logs\07_restore_full_stock_lock.log"

net session >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Please right-click this file and choose "Run as administrator"!
    pause
    exit /b 1
)
if /I not "%SESSIONNAME%"=="Console" (
    echo [WARN] SESSIONNAME="%SESSIONNAME%". WinUSB fails over SSH ^(Session 0^)!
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

for %%F in (boot.img vbmeta.img vbmeta_system.img vbmeta_vendor.img seccfg.bin) do (
    if not exist "%BDIR%\%%F" (
        echo [ERROR] Missing %BDIR%\%%F! Copy your original backup to %BDIR%\ first.
        pause
        exit /b 1
    )
)

echo ================================================================
echo  DANGER: FULL STOCK RESTORE + BOOTLOADER RELOCK!
echo ================================================================
echo  Prerequisites:
echo    - Installed firmware must match the backup in %BDIR%\
echo      (e.g. RMX3430216B1_11_F.24, Android 13).
echo    - super/system/vendor/recovery/dtbo must be unmodified stock!
echo      (Otherwise relocking triggers Red State / dm-verity failure.)
echo    - ALL USER DATA will be ERASED (metadata, userdata, md_udc).
echo.
echo  Order of operations:
echo    1. Flash stock boot, vbmeta, vbmeta_system, vbmeta_vendor
echo    2. Erase metadata, userdata, md_udc
echo    3. Restore original locked seccfg.bin (ONLY if step 1 succeeded)
echo    4. Reset device
echo ================================================================
set "CONFIRM="
set /p "CONFIRM=Type LOCK in capital letters to proceed (anything else cancels): "
if not "%CONFIRM%"=="LOCK" (
    echo Cancelled.
    pause
    exit /b 0
)

cd /d "%WORKDIR%\mtkclient"
set "PATH=%WORKDIR%\mtkclient\mtkclient\Windows;%PATH%"

echo === [1/4] Restoring stock boot + vbmeta* ===
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py w boot,vbmeta,vbmeta_system,vbmeta_vendor "%BDIR%\boot.img,%BDIR%\vbmeta.img,%BDIR%\vbmeta_system.img,%BDIR%\vbmeta_vendor.img"
if errorlevel 1 goto :fail

echo === [2/4] Erasing metadata,userdata,md_udc ===
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py e metadata,userdata,md_udc
if errorlevel 1 goto :fail

echo === [3/4] Restoring original locked seccfg.bin ===
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py w seccfg "%BDIR%\seccfg.bin"
if errorlevel 1 goto :fail

echo === [4/4] Resetting device ===
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py reset
if errorlevel 1 goto :fail

echo.
echo [SUCCESS] Stock boot/vbmeta/seccfg restored and bootloader relocked!
echo           Unplug USB and power ON (first boot takes ~1-2 min).
pause
exit /b 0

:fail
echo.
echo [ERROR] Restore failed! See %LOG%.
echo         If device is in Red State, re-run 04_unlock_and_disable_avb.bat or re-flash via BROM.
pause
exit /b 1
