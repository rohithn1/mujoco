#!/bin/bash

echo "Starting MuJoCo Model Viewer Servers..."
echo "======================================="

# Check if Python is installed
if ! command -v python3 &> /dev/null; then
    echo "Error: Python 3 is not installed"
    exit 1
fi

# Install dependencies if needed
echo "Checking Python dependencies..."
pip3 install -q mujoco aiohttp aiohttp-cors pillow opencv-python numpy 2>/dev/null || {
    echo "Installing dependencies..."
    pip3 install mujoco aiohttp aiohttp-cors pillow opencv-python numpy
}

# Kill any existing servers on these ports
echo "Stopping any existing servers..."
lsof -ti:8001 | xargs kill -9 2>/dev/null
lsof -ti:8002 | xargs kill -9 2>/dev/null

# Start the model server in background
echo ""
echo "Starting Model Server on port 8001..."
python3 serve_models.py &
MODEL_SERVER_PID=$!
echo "Model Server PID: $MODEL_SERVER_PID"

# Give it a moment to start
sleep 2

# Start the render server in background
echo ""
echo "Starting Render Server on port 8002..."
python3 mujoco_render_server.py &
RENDER_SERVER_PID=$!
echo "Render Server PID: $RENDER_SERVER_PID"

# Give it a moment to start
sleep 2

echo ""
echo "======================================="
echo "Servers are running!"
echo ""
echo "Model Server:  http://localhost:8001"
echo "Render Server: http://localhost:8002"
echo "WebSocket:     ws://localhost:8002/ws"
echo ""
echo "Open your browser to:"
echo "  http://localhost:8001/mujoco_xml_loader_vfs.html"
echo ""
echo "Press Ctrl+C to stop all servers"
echo "======================================="

# Function to cleanup on exit
cleanup() {
    echo ""
    echo "Stopping servers..."
    kill $MODEL_SERVER_PID 2>/dev/null
    kill $RENDER_SERVER_PID 2>/dev/null
    echo "Servers stopped."
    exit 0
}

# Set trap to cleanup on Ctrl+C
trap cleanup INT

# Wait for servers
wait
