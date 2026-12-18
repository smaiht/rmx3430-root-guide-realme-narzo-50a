@echo off
setlocal EnableExtensions
title RMX3430 - Step 02: Backup 17 Critical Partitions

set "WORKDIR=C:\rmx3430"
set "PY=%WORKDIR%\venv\Scripts\python.exe"
set "LOG=%WORKDIR%\logs\02_backup.log"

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

REM --- Never silently overwrite an existing original locked backup ---
set "BDIR=%WORKDIR%\backup"
if exist "%WORKDIR%\backup\seccfg.bin" (
    for /f "delims=" %%T in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do (
        set "BDIR=%WORKDIR%\backup_%%T"
    )
    echo [INFO] Existing backup detected at %WORKDIR%\backup\seccfg.bin
    echo        Saving new dump to a separate timestamped folder so the original stays untouched.
)
if not exist "%BDIR%" mkdir "%BDIR%"

echo ================================================================
echo  Step 02: Backup 17 critical partitions (~305 MiB / ~320 MB)
echo  Target: %BDIR%
echo  Includes: seccfg, nvram, nvdata, nvcfg, protect1/2, persist,
echo            proinfo, boot, vbmeta*, lk, lk2, oppo_custom, misc, para
echo ================================================================
echo  If the phone is already in DA mode from Step 01, it starts at once.
echo  Otherwise: power OFF phone, hold Vol+ + Vol-, plug USB into PC.
echo ================================================================
echo.

set "PARTS=seccfg,nvram,nvdata,nvcfg,protect1,protect2,persist,proinfo,boot,vbmeta,vbmeta_system,vbmeta_vendor,lk,lk2,oppo_custom,misc,para"
set "FILES=%BDIR%\seccfg.bin,%BDIR%\nvram.bin,%BDIR%\nvdata.bin,%BDIR%\nvcfg.bin,%BDIR%\protect1.bin,%BDIR%\protect2.bin,%BDIR%\persist.bin,%BDIR%\proinfo.bin,%BDIR%\boot.img,%BDIR%\vbmeta.img,%BDIR%\vbmeta_system.img,%BDIR%\vbmeta_vendor.img,%BDIR%\lk.img,%BDIR%\lk2.img,%BDIR%\oppo_custom.bin,%BDIR%\misc.bin,%BDIR%\para.bin"

cd /d "%WORKDIR%\mtkclient"
set "PATH=%WORKDIR%\mtkclient\mtkclient\Windows;%PATH%"
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py r "%PARTS%" "%FILES%"
set "RC=%ERRORLEVEL%"

echo.
echo === Verifying dumped files in %BDIR% ===
set "BAD=0"
for %%F in (seccfg.bin nvram.bin nvdata.bin nvcfg.bin protect1.bin protect2.bin persist.bin proinfo.bin boot.img vbmeta.img vbmeta_system.img vbmeta_vendor.img lk.img lk2.img oppo_custom.bin misc.bin para.bin) do (
    if not exist "%BDIR%\%%F" (
        echo [MISSING] %%F
        set "BAD=1"
    ) else (
        for %%S in ("%BDIR%\%%F") do (
            if "%%~zS"=="0" (
                echo [EMPTY] %%F
                set "BAD=1"
            ) else (
                echo [OK] %%F ^(%%~zS bytes^)
            )
        )
    )
)

echo.
if "%RC%"=="0" if "%BAD%"=="0" (
    echo [SUCCESS] All 17 partitions backed up to %BDIR%
    echo           COPY THIS FOLDER TO A SAFE PLACE ^(Mac/cloud/USB^) BEFORE UNLOCKING!
) else (
    echo [ERROR] Backup incomplete ^(rc=%RC%, bad=%BAD%^). See: %LOG%
)
pause
exit /b %RC%
