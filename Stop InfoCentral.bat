@echo off
title InfoCentral
cd /d "%~dp0"

echo ============================================
echo   Stopping InfoCentral...
echo ============================================
echo.

docker compose down
if %errorlevel% neq 0 (
    echo.
    echo ERROR: Failed to stop InfoCentral.
    echo Make sure Docker Desktop is running.
    echo.
    pause
    exit /b 1
)

echo.
echo InfoCentral has been stopped.
echo.
pause
