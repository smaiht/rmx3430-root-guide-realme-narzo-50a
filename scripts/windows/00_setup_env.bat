@echo off
setlocal EnableExtensions
title RMX3430 - Step 00: Setup mtkclient Environment

for %%I in ("%~dp0..\..") do set "KITDIR=%%~fI"
set "WORKDIR=C:\rmx3430"
set "PATCHES=%KITDIR%\patches"
set "MTK_COMMIT=f591dcffa90684ea6e6973c373dd06a8a0a5c640"
set "MTK_URL=https://github.com/bkerler/mtkclient/archive/%MTK_COMMIT%.tar.gz"
set "LOCAL_ARCHIVE=%KITDIR%\tools\mtkclient-v2.1.4-f591dcf.tar.gz"

echo ================================================================
echo  RMX3430 Root Guide - Step 00: Setup mtkclient on Windows
echo ================================================================
echo  Repo folder: %KITDIR%
echo  Work folder: %WORKDIR%
echo  mtkclient  : bkerler/mtkclient @ %MTK_COMMIT:~0,12%
echo.

net session >nul 2>&1
if errorlevel 1 (
    echo [WARN] Not running as Administrator. Recommended: Right-click -^> Run as Administrator.
    echo.
)

REM --- Find a real Python 3.10-3.13 (skip Windows Store stub) ---
set "SYS_PY="
where py >nul 2>&1
if not errorlevel 1 (
    for /f "delims=" %%P in ('py -3 -c "import sys; print(sys.executable)" 2^>nul') do set "SYS_PY=%%P"
)
if not defined SYS_PY if exist "C:\Program Files\Python312\python.exe" set "SYS_PY=C:\Program Files\Python312\python.exe"
if not defined SYS_PY (
    for /f "delims=" %%P in ('where python 2^>nul') do (
        echo "%%P" | findstr /I "WindowsApps" >nul || (
            if not defined SYS_PY set "SYS_PY=%%P"
        )
    )
)
if not defined SYS_PY (
    echo [ERROR] Python 3.10-3.13 not found!
    echo         Install official Python from https://www.python.org/downloads/windows/
    echo         ^(check "Add python.exe to PATH"^), then re-run this script.
    pause
    exit /b 1
)
echo [OK] Using Python: %SYS_PY%
"%SYS_PY%" --version
echo.

REM --- Create workspace ---
if not exist "%WORKDIR%" mkdir "%WORKDIR%"
if not exist "%WORKDIR%\backup" mkdir "%WORKDIR%\backup"
if not exist "%WORKDIR%\logs" mkdir "%WORKDIR%\logs"

REM --- Copy helper Python scripts ---
for %%S in (apply_mtkclient_patches.py make_vbmeta_disabled.py mtk_run.py) do (
    if not exist "%PATCHES%\%%S" (
        echo [ERROR] Missing %PATCHES%\%%S
        pause
        exit /b 1
    )
    copy /Y "%PATCHES%\%%S" "%WORKDIR%\" >nul
)

REM --- Obtain pinned mtkclient source (if missing) ---
if exist "%WORKDIR%\mtkclient\mtk.py" (
    echo [OK] mtkclient already exists at %WORKDIR%\mtkclient
) else if exist "%LOCAL_ARCHIVE%" (
    echo [..] Extracting local archive %LOCAL_ARCHIVE% ...
    tar -xzf "%LOCAL_ARCHIVE%" -C "%WORKDIR%"
    if errorlevel 1 (
        echo [ERROR] Failed to extract %LOCAL_ARCHIVE%!
        pause
        exit /b 1
    )
    echo [OK] Extracted mtkclient.
) else (
    echo [..] Downloading bkerler/mtkclient ^(%MTK_COMMIT:~0,12%^) ...
    mkdir "%WORKDIR%\mtkclient" 2>nul
    curl.exe -fSL "%MTK_URL%" -o "%WORKDIR%\mtkclient.tar.gz"
    if errorlevel 1 (
        echo [ERROR] Download failed! Check internet connection or download manually from:
        echo         %MTK_URL%
        rmdir "%WORKDIR%\mtkclient" 2>nul
        pause
        exit /b 1
    )
    echo [..] Extracting mtkclient.tar.gz ...
    tar -xzf "%WORKDIR%\mtkclient.tar.gz" --strip-components=1 -C "%WORKDIR%\mtkclient"
    if errorlevel 1 (
        echo [ERROR] Extraction failed!
        pause
        exit /b 1
    )
    del /f /q "%WORKDIR%\mtkclient.tar.gz" 2>nul
    echo [OK] Downloaded and extracted mtkclient.
)

REM --- Apply Windows 11 (26200) + RMX3430 patches ---
echo.
echo [..] Applying mtkclient patches (disable USE_USBDK fallback + ignore 0E8D:20FF)...
"%SYS_PY%" "%WORKDIR%\apply_mtkclient_patches.py" "%WORKDIR%\mtkclient"
if errorlevel 1 (
    echo [ERROR] Patch failed! Check output above and patches\mtkclient_win11_26200.patch.
    pause
    exit /b 1
)

REM --- Create venv and install minimal CLI dependencies ---
echo.
if not exist "%WORKDIR%\venv\Scripts\python.exe" (
    echo [..] Creating Python venv at %WORKDIR%\venv ...
    "%SYS_PY%" -m venv "%WORKDIR%\venv"
    if errorlevel 1 (
        echo [ERROR] Failed to create venv.
        pause
        exit /b 1
    )
)
echo [..] Installing Python dependencies (pyusb, pycryptodome, pycryptodomex, colorama, pyserial)...
"%WORKDIR%\venv\Scripts\pip.exe" install --upgrade pip
"%WORKDIR%\venv\Scripts\pip.exe" install pyusb pycryptodome pycryptodomex colorama pyserial
if errorlevel 1 (
    echo [ERROR] pip install failed. Check internet connection.
    pause
    exit /b 1
)

REM --- Verify mtk.py & bundled libusb1 backend ---
echo.
echo [..] Verifying libusb1 backend and mtk.py...
set "PATH=%WORKDIR%\mtkclient\mtkclient\Windows;%PATH%"
"%WORKDIR%\venv\Scripts\python.exe" -c "import usb.backend.libusb1 as l, usb.core; b=l.get_backend(); assert b is not None, 'libusb1 not loaded'; print('[OK] libusb1:', b); print('[OK] visible USB devices:', len(list(usb.core.find(find_all=True, backend=b))))"
if errorlevel 1 (
    echo [ERROR] libusb1 verification failed!
    pause
    exit /b 1
)
"%WORKDIR%\venv\Scripts\python.exe" "%WORKDIR%\mtkclient\mtk.py" --help | findstr /C:"MTK Flash/Exploit Client"

echo.
echo ================================================================
echo  SETUP COMPLETE!
echo  IMPORTANT: Do NOT install UsbDk on Windows 11 build 26200!
echo  Next step: Download Zadig from https://github.com/pbatard/libwdi/releases
echo             ^(or https://zadig.akeo.ie/^) and install WinUSB for:
echo    1^) VID 0E8D / PID 0003  ^(MediaTek BROM^)
echo    2^) VID 22D9 / PID 0006  ^(OPLUS Preloader^)
echo  Close Zadig, then run 01_check_printgpt.bat as Administrator
echo  from the local Windows Desktop ^(NOT over SSH / Session 0^).
echo ================================================================
pause
exit /b 0
