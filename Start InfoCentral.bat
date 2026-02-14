@echo off
title InfoCentral
cd /d "%~dp0"

echo ============================================
echo   Starting InfoCentral - please wait...
echo ============================================
echo.

REM Stop any existing instance
docker compose down >nul 2>&1

REM Build and start the container
echo Building and starting the container...
docker compose up -d --build
if %errorlevel% neq 0 (
    echo.
    echo ERROR: Failed to start InfoCentral.
    echo Make sure Docker Desktop is running and try again.
    echo.
    pause
    exit /b 1
)

echo.
echo Waiting for InfoCentral to be ready...

REM Wait for noVNC to become available (up to 60 seconds)
set /a attempts=0
:wait_loop
if %attempts% geq 30 goto timeout
timeout /t 2 /nobreak >nul
powershell -Command "(Invoke-WebRequest -Uri http://localhost:6080 -UseBasicParsing -TimeoutSec 2).StatusCode" >nul 2>&1
if %errorlevel% equ 0 goto ready
set /a attempts+=1
goto wait_loop

:timeout
echo.
echo InfoCentral is taking longer than expected to start.
echo You can try opening your browser manually to:
echo   http://localhost:6080/vnc.html
echo.
pause
exit /b 1

:ready
echo.
echo ============================================
echo   InfoCentral is ready!
echo   Opening in your browser now...
echo ============================================
start "" "http://localhost:6080/vnc.html"
