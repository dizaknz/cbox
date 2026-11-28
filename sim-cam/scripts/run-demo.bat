@echo off
REM ── run-demo.bat ────────────────────────────────────────────────
REM Runs the full local demo: eventd + multiple sensord instances.
REM On Windows, Unix sockets are stubbed (services start but can't connect).
REM For full end-to-end testing, use WSL or Linux.
REM
REM Usage:
REM   run-demo.bat [clang^|msvc] [--supervisor]
REM ────────────────────────────────────────────────────────────────

setlocal EnableDelayedExpansion

set "SCRIPT_DIR=%~dp0"
set "PROJECT_DIR=%SCRIPT_DIR%.."

REM ── Detect toolchain ────────────────────────────────────────────
set TOOLCHAIN=
if "%~1"=="clang" set TOOLCHAIN=clang
if "%~1"=="msvc" set TOOLCHAIN=msvc

if "%TOOLCHAIN%"=="" (
    if exist "%PROJECT_DIR%\build\host-debug-clang" (
        set TOOLCHAIN=clang
    ) else if exist "%PROJECT_DIR%\build\host-debug-vs2026" (
        set TOOLCHAIN=msvc
    ) else if exist "%PROJECT_DIR%\build\host-debug-vs2022" (
        set TOOLCHAIN=msvc
    ) else (
        echo ERROR: No build directory found.
        echo Run: cmake --preset=host-debug-clang (or vs2022)
        pause
        exit /b 1
    )
)

REM ── Set paths ───────────────────────────────────────────────────
if "%TOOLCHAIN%"=="clang" (
    set "BUILD_DIR=%PROJECT_DIR%\build\host-debug-clang"
    set "BIN_SUBDIR=device\camera"
) else (
    if exist "%PROJECT_DIR%\build\host-debug-vs2026" (
        set "BUILD_DIR=%PROJECT_DIR%\build\host-debug-vs2026"
    ) else if exist "%PROJECT_DIR%\build\host-debug-vs2022" (
        set "BUILD_DIR=%PROJECT_DIR%\build\host-debug-vs2022"
    ) else (
        set "BUILD_DIR=%PROJECT_DIR%\build\host-debug-vs2019"
    )
    set "BIN_SUBDIR=device\camera\Debug"
)

set "EVENTD_EXE=%BUILD_DIR%\%BIN_SUBDIR%\eventd.exe"
set "SENSORD_EXE=%BUILD_DIR%\%BIN_SUBDIR%\sensord.exe"
set "SUPERVISOR_EXE=%BUILD_DIR%\%BIN_SUBDIR%\sim-supervisor.exe"
set "BASE_DIR=%PROJECT_DIR%\sim-out-demo"

REM ── Check binaries ──────────────────────────────────────────────
if not exist "%EVENTD_EXE%" (
    echo ERROR: eventd.exe not found at %EVENTD_EXE%
    pause
    exit /b 1
)
if not exist "%SENSORD_EXE%" (
    echo ERROR: sensord.exe not found at %SENSORD_EXE%
    pause
    exit /b 1
)

REM ── Parse --supervisor flag ─────────────────────────────────────
set RUN_SUPERVISOR=0
if "%~2"=="--supervisor" set RUN_SUPERVISOR=1

REM ── Clean and prepare ───────────────────────────────────────────
if exist "%BASE_DIR%" rmdir /s /q "%BASE_DIR%"
mkdir "%BASE_DIR%"

echo.
echo ================================================================
echo          Sim-Cam Local Demo — Starting
echo ================================================================
echo Toolchain : %TOOLCHAIN%
echo Build dir : %BUILD_DIR%
echo Scenario  : sim\scenario-demo.yml
echo Devices   : 3
echo.

REM ── Start eventd ────────────────────────────────────────────────
echo [1/4] Starting eventd (event policy engine)...
start /B "" "%EVENTD_EXE%" --listen /tmp/eventd.sock --cooldown 10 ^
    --device-id a1b2c3d4e5f60004a1b2c3d4e5f60004 --tenant-id deadbeef000000000000000000000001
set EVENTD_PID=!ERRORLEVEL!
timeout /t 2 /nobreak >nul
echo       Started (PID: !ERRORLEVEL!)

REM ── Start sensord instances ─────────────────────────────────────
echo.
echo [2/4] Starting sensord instances...
echo.

echo   [A] Front-door sensor (rate=120/hr, debounce=500ms)
start /B "" "%SENSORD_EXE%" --sensor-id 1 --rate 120 --debounce 500 ^
    --device-id a1b2c3d4e5f60001a1b2c3d4e5f60001 ^
    --tenant-id tenant-demo0000000001 --eventd /tmp/eventd.sock
echo       PID: !ERRORLEVEL!

echo   [B] Perimeter sensor (rate=6/hr, debounce=1000ms)
start /B "" "%SENSORD_EXE%" --sensor-id 2 --rate 6 --debounce 1000 ^
    --device-id a1b2c3d4e5f60002a1b2c3d4e5f60002 ^
    --tenant-id tenant-demo0000000001 --eventd /tmp/eventd.sock
echo       PID: !ERRORLEVEL!

echo   [C] Parking-lot sensor (rate=40/hr, debounce=500ms)
start /B "" "%SENSORD_EXE%" --sensor-id 1 --rate 40 --debounce 500 ^
    --device-id a1b2c3d4e5f60003a1b2c3d4e5f60003 ^
    --tenant-id tenant-demo0000000002 --eventd /tmp/eventd.sock
echo       PID: !ERRORLEVEL!

timeout /t 2 /nobreak >nul

REM ── Start supervisor (optional) ─────────────────────────────────
if %RUN_SUPERVISOR%==1 (
    if exist "%SUPERVISOR_EXE%" (
        echo.
        echo [3/4] Starting sim-supervisor...
        start /B "" "%SUPERVISOR_EXE%" --scenario "%PROJECT_DIR%\sim\scenario-demo.yml" --devices 3 --base-dir "%BASE_DIR%"
        echo       Started
        timeout /t 2 /nobreak >nul
    )
)

echo.
echo [4/4] Demo running!
echo.
echo   Watch the console windows above for service output.
echo   Close all windows or press Ctrl+C to stop.
echo.
if %RUN_SUPERVISOR%==0 (
    echo   Tip: run "run-demo.bat %TOOLCHAIN% --supervisor" to also launch the simulator.
)
echo.

REM ── Wait for user ───────────────────────────────────────────────
echo Press any key to stop all services...
pause >nul

REM Kill all child processes
taskkill /F /IM eventd.exe 2>nul
taskkill /F /IM sensord.exe 2>nul
taskkill /F /IM sim-supervisor.exe 2>nul

echo Services stopped.
endlocal
