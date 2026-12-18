@echo off
setlocal EnableExtensions
title RMX3430 - Step 03: Generate vbmeta_disabled.img

for %%I in ("%~dp0..\..") do set "KITDIR=%%~fI"
set "WORKDIR=C:\rmx3430"
set "PY=%WORKDIR%\venv\Scripts\python.exe"
set "SCRIPT=%WORKDIR%\make_vbmeta_disabled.py"
if not exist "%SCRIPT%" set "SCRIPT=%KITDIR%\patches\make_vbmeta_disabled.py"

if not exist "%PY%" (
    echo [ERROR] Missing %PY%. Run 00_setup_env.bat first!
    pause
    exit /b 1
)
if not exist "%WORKDIR%\backup\vbmeta.img" (
    echo [ERROR] Missing %WORKDIR%\backup\vbmeta.img. Run 02_backup_critical.bat first!
    pause
    exit /b 1
)

echo ================================================================
echo  Step 03: Validate boot.img/vbmeta.img and create vbmeta_disabled
echo  Sets AVB2 flags = 0x03 (offset 0x78..0x7B: disable verity/AVB)
echo ================================================================
echo.

"%PY%" "%SCRIPT%" "%WORKDIR%\backup\vbmeta.img" "%WORKDIR%\vbmeta_disabled.img" "%WORKDIR%\backup\boot.img"
set "RC=%ERRORLEVEL%"

echo.
if "%RC%"=="0" (
    echo [OK] Created %WORKDIR%\vbmeta_disabled.img
) else (
    echo [ERROR] Failed with exit code %RC%
)
pause
exit /b %RC%
