#!/bin/bash

echo "========================================="
echo "  🤖 MuJoCo Combined Server"
echo "========================================="

# Check if Python is installed
if ! command -v python3 &> /dev/null; then
    echo "Error: Python 3 is not installed"
    exit 1
fi

# Install dependencies if needed
echo "Checking Python dependencies..."
python3 -c "import mujoco, aiohttp, aiohttp_cors, PIL" 2>/dev/null || {
    echo "Installing required packages..."
    pip3 install mujoco aiohttp aiohttp-cors pillow numpy
}

# Kill any existing server on port 8001
echo "Stopping any existing server..."
lsof -ti:8001 | xargs kill -9 2>/dev/null

# Start the combined server
echo ""
echo "Starting Combined Server on port 8001..."
echo ""
python3 mujoco_combined_server.py

# The script will block here until Ctrl+C is pressed
