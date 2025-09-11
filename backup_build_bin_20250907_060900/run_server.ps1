# MuJoCo Server Launcher with MuJoCo Menagerie
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "   MuJoCo Server with MuJoCo Menagerie" -ForegroundColor Yellow
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Set the correct models path
$modelsPath = "C:\Users\Rohith\squarecube\mujoco_menagerie"

# Check if models directory exists
if (Test-Path $modelsPath) {
    Write-Host "✓ Found MuJoCo Menagerie at: $modelsPath" -ForegroundColor Green
    $modelCount = (Get-ChildItem -Path $modelsPath -Directory | Where-Object { $_.Name -notlike ".*" }).Count
    Write-Host "✓ Found $modelCount models" -ForegroundColor Green
} else {
    Write-Host "✗ Models directory not found at: $modelsPath" -ForegroundColor Red
    Write-Host "Please check the path or specify with --models parameter" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Starting server..." -ForegroundColor Cyan
Write-Host ""

# Run the server
python mujoco_server.py --models $modelsPath

Write-Host ""
Write-Host "Server stopped." -ForegroundColor Yellow
Read-Host "Press Enter to exit"
