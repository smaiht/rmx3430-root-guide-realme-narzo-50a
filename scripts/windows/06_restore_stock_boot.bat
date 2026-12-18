@echo off
setlocal EnableExtensions
title RMX3430 - Step 06: Restore Stock boot.img (Recovery / No Wipe)

for %%I in ("%~dp0..\..") do set "KITDIR=%%~fI"
set "WORKDIR=C:\rmx3430"
set "PY=%WORKDIR%\venv\Scripts\python.exe"
set "LOG=%WORKDIR%\logs\06_restore_stock_boot.log"

set "IMG=%~1"
if not defined IMG if exist "%WORKDIR%\backup\boot.img" set "IMG=%WORKDIR%\backup\boot.img"
if not defined IMG if exist "%KITDIR%\backup\boot.img" set "IMG=%KITDIR%\backup\boot.img"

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
if not exist "%IMG%" (
    echo [ERROR] Stock boot.img not found at %WORKDIR%\backup\boot.img or %KITDIR%\backup\boot.img!
    pause
    exit /b 1
)

echo ================================================================
echo  Step 06: Restore stock boot.img (removes Magisk, keeps userdata)
echo  Image: %IMG%
echo  Use this if a Magisk module/patch causes a bootloop.
echo ================================================================
echo  If stuck in bootloop: hold Power + Vol+ + Vol- for ~10-12 sec
echo  until screen turns off, then release Power and keep Vol+ + Vol-
echo  while plugging USB into Windows PC.
echo ================================================================
echo.

cd /d "%WORKDIR%\mtkclient"
set "PATH=%WORKDIR%\mtkclient\mtkclient\Windows;%PATH%"

"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py w boot "%IMG%"
if errorlevel 1 goto :fail

"%PY%" -u "%WORKDIR%\mtk_run.py" "%LOG%" "%PY%" -u mtk.py reset
if errorlevel 1 goto :fail

echo.
echo [SUCCESS] Stock boot.img restored! Unplug USB and power ON.
pause
exit /b 0

:fail
echo.
echo [ERROR] Restore failed! See %LOG%.
pause
exit /b 1
