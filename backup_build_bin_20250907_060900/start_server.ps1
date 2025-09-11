# MuJoCo Server Launcher for Windows PowerShell
# Run with: .\start_server.ps1

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "   🤖 MuJoCo Server for Windows" -ForegroundColor Yellow
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Check if Python is installed
$pythonCmd = Get-Command python -ErrorAction SilentlyContinue
if (-not $pythonCmd) {
    $pythonCmd = Get-Command python3 -ErrorAction SilentlyContinue
}

if (-not $pythonCmd) {
    Write-Host "ERROR: Python is not installed or not in PATH" -ForegroundColor Red
    Write-Host "Please install Python from: https://www.python.org/downloads/" -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}

$python = $pythonCmd.Name
Write-Host "✓ Found Python: $python" -ForegroundColor Green

# Check if we're in the right directory
if (-not (Test-Path "mujoco_server.py")) {
    Write-Host "ERROR: mujoco_server.py not found in current directory" -ForegroundColor Red
    Write-Host "Please run this script from the build/bin directory" -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}

# Kill any existing process on port 8001
Write-Host "Checking for existing servers..." -ForegroundColor Gray
$existingProcess = Get-NetTCPConnection -LocalPort 8001 -ErrorAction SilentlyContinue
if ($existingProcess) {
    Write-Host "Stopping existing server on port 8001..." -ForegroundColor Yellow
    Stop-Process -Id $existingProcess.OwningProcess -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
}

Write-Host ""
Write-Host "Starting MuJoCo Server..." -ForegroundColor Green
Write-Host "Server will run at: http://localhost:8001" -ForegroundColor Cyan
Write-Host ""

# Run the server
& $python mujoco_server.py

# If server exits, pause
Write-Host ""
Write-Host "Server stopped." -ForegroundColor Yellow
Read-Host "Press Enter to exit"
