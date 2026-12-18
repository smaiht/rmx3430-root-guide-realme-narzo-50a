@echo off
setlocal EnableExtensions
title RMX3430 - Step 01: Check Connection (printgpt)

set "WORKDIR=C:\rmx3430"
set "PY=%WORKDIR%\venv\Scripts\python.exe"
set "LOG=%WORKDIR%\logs\01_printgpt.log"

call :preflight || exit /b 1

echo ================================================================
echo  Step 01: Read-only check (printgpt)
echo  Safe: does NOT modify anything on the phone.
echo ================================================================
echo  1. Power OFF the phone completely and unplug USB.
echo  2. Wait 3 seconds.
echo  3. Hold BOTH Vol+ and Vol- (do NOT press Power).
echo  4. Plug USB cable into this Windows PC and hold ~4-5 seconds.
echo  Note: "upload_data failed 0x1d18" during Preloader-^>BROM crash
echo        is NORMAL on RMX3430. Wait for the GPT Table output!
echo ================================================================
echo.

cd /d "%WORKDIR%\mtkclient"
set "PATH=%WORKDIR%\mtkclient\mtkclient\Windows;%PATH%"
"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py printgpt
set "RC=%ERRORLEVEL%"

echo.
if "%RC%"=="0" (
    echo [OK] printgpt finished! Log saved to: %LOG%
    echo      TIP: Keep USB cable plugged in if you plan to run Step 02 next
    echo           ^(the active DA session will be reused immediately^).
) else (
    echo [ERROR] printgpt exited with code %RC%. See: %LOG%
)
pause
exit /b %RC%

:preflight
net session >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Please right-click this file and choose "Run as administrator"!
    pause
    exit /b 1
)
if /I not "%SESSIONNAME%"=="Console" (
    echo [WARN] SESSIONNAME="%SESSIONNAME%" ^(not Console^).
    echo        Running WinUSB over SSH / Session 0 fails with Access Denied [5]!
    echo        Launch this script directly on the Windows Desktop instead.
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
exit /b 0
