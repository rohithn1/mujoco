# MuJoCo Server for Windows

## Quick Start (Windows)

### Option 1: Double-click to run
1. Navigate to `build/bin` folder
2. Double-click `start_server.bat`
3. Open browser to http://localhost:8001

### Option 2: PowerShell
```powershell
cd build\bin
.\start_server.ps1
```

### Option 3: Command Prompt
```cmd
cd build\bin
start_server.bat
```

### Option 4: Direct Python
```cmd
cd build\bin
python mujoco_server.py
```

## What You Get

**Single Python file** (`mujoco_server.py`) that:
- ✅ Runs on Windows, Linux, and Mac
- ✅ Auto-installs dependencies if missing
- ✅ Serves MuJoCo models via HTTP
- ✅ Renders physics at 60 FPS with Python MuJoCo
- ✅ Streams video to browser via WebSocket
- ✅ All on single port (8001)

## Features

### 🎯 Windows-Optimized
- Works in PowerShell, Command Prompt, or Windows Terminal
- Auto-detects Python installation
- Kills existing servers automatically
- Clear console output with colors

### 📦 Auto-Dependency Installation
The server automatically checks and installs:
- `mujoco` - Physics engine
- `aiohttp` - Web server
- `aiohttp-cors` - CORS support
- `pillow` - Image processing
- `numpy` - Numerical computing

### 🖼️ Picture-in-Picture Rendering
When you click "Simulate":
- Main canvas shows Three.js visualization
- Overlay shows MuJoCo Python rendering at 60 FPS
- Real physics simulation with accurate dynamics

## File Structure

```
build/bin/
├── mujoco_server.py              # Main server (single file!)
├── start_server.bat              # Windows batch launcher
├── start_server.ps1              # PowerShell launcher
├── mujoco_xml_loader_vfs.html   # Web interface
└── models/                       # Your MuJoCo models
    ├── unitree_go1/
    ├── franka_panda/
    └── ...
```

## Usage

### 1. Start Server
Any of these methods work:
- Double-click `start_server.bat`
- Run `.\start_server.ps1` in PowerShell
- Run `python mujoco_server.py`

### 2. Open Browser
Navigate to: http://localhost:8001

### 3. Load Model
1. Select model from dropdown
2. Choose XML file
3. Click "Load Model"

### 4. Simulate
Click "▶ Simulate" to see:
- Physics simulation running
- Video overlay in top-right corner
- 60 FPS MuJoCo rendering

## Command Line Options

```powershell
# Default (localhost:8001)
python mujoco_server.py

# Custom port
python mujoco_server.py --port 8080

# Allow external connections
python mujoco_server.py --host 0.0.0.0

# Custom models directory
python mujoco_server.py --models C:\my_models

# Help
python mujoco_server.py --help
```

## Troubleshooting

### "Python not found"
Install Python from https://www.python.org/downloads/
Make sure to check "Add Python to PATH" during installation.

### "Port 8001 already in use"
The scripts automatically kill existing servers. If issue persists:
```powershell
# In PowerShell
Get-Process -Name python | Stop-Process -Force
```

### "Module not found"
The server auto-installs dependencies. If it fails:
```powershell
pip install mujoco aiohttp aiohttp-cors pillow numpy
```

### "Models not found"
Ensure models are in `build/bin/models/` or specify path:
```powershell
python mujoco_server.py --models C:\path\to\models
```

## Server Endpoints

| Endpoint | Description |
|----------|-------------|
| `/` | Welcome page with instructions |
| `/mujoco_xml_loader_vfs.html` | Main viewer interface |
| `/models` | List available models (JSON) |
| `/models/{name}` | List files in model |
| `/models/{name}/{file}` | Serve model file |
| `/ws` | WebSocket for video streaming |
| `/status` | Server status (JSON) |

## Tips for Windows Users

1. **Windows Defender**: May briefly scan `mujoco_server.py` on first run
2. **Firewall**: If prompted, allow Python through firewall for local connections
3. **Performance**: Close other applications for best 60 FPS streaming
4. **Browser**: Chrome or Edge recommended for best WebSocket performance

## Architecture

```
┌─────────────────────────────────┐
│     Windows Browser             │
├─────────────────────────────────┤
│ Three.js │ MuJoCo Video Overlay │
└────┬─────┴──────────┬───────────┘
     │ HTTP           │ WebSocket
     ▼                ▼
┌─────────────────────────────────┐
│    mujoco_server.py (Port 8001) │
├─────────────────────────────────┤
│ Model Server │ Physics Renderer │
└──────┬───────┴──────────┬───────┘
       │                  │
       ▼                  ▼
   Model Files      MuJoCo Engine
```

## Why Single File?

- **Simplicity**: One file to run, no complex setup
- **Portability**: Copy anywhere and run
- **Windows-friendly**: No bash scripts or Unix tools needed
- **Self-contained**: Auto-installs what it needs

---

**Enjoy MuJoCo physics on Windows!** 🚀

*For issues or questions, check the console output - the server provides helpful error messages.*
