@echo off
title MuJoCo Server - MuJoCo Menagerie
color 0A

echo ============================================
echo    MuJoCo Server with MuJoCo Menagerie
echo ============================================
echo.

:: Run the server with the correct models path
python mujoco_server.py --models "C:\Users\Rohith\squarecube\mujoco_menagerie"

pause
