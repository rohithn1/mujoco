@echo off
title MuJoCo Server
color 0E

echo ============================================
echo    MuJoCo Server for Windows
echo ============================================
echo.

:: Check if Python is available
where python >nul 2>&1
if %errorlevel% neq 0 (
    where python3 >nul 2>&1
    if %errorlevel% neq 0 (
        echo ERROR: Python is not installed or not in PATH
        echo Please install Python from: https://www.python.org/downloads/
        pause
        exit /b 1
    )
    set PYTHON=python3
) else (
    set PYTHON=python
)

echo Found Python: %PYTHON%
echo.

:: Check if mujoco_server.py exists
if not exist "mujoco_server.py" (
    echo ERROR: mujoco_server.py not found
    echo Please run this from the build/bin directory
    pause
    exit /b 1
)

:: Kill any existing process on port 8001 (Windows specific)
echo Checking for existing servers...
for /f "tokens=5" %%a in ('netstat -aon ^| findstr :8001') do (
    echo Stopping existing server...
    taskkill /F /PID %%a >nul 2>&1
)

echo.
echo Starting MuJoCo Server...
echo Server will run at: http://localhost:8001
echo.
echo Press Ctrl+C to stop the server
echo ============================================
echo.

:: Run the server
%PYTHON% mujoco_server.py

:: If we get here, server was stopped
echo.
echo Server stopped.
pause
