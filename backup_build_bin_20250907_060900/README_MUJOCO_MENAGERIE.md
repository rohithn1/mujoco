# MuJoCo Server with MuJoCo Menagerie

## Quick Start

Your models are in: `C:\Users\Rohith\squarecube\mujoco_menagerie`

### Option 1: Use the Launcher Scripts
```powershell
# PowerShell
.\run_server.ps1

# OR Command Prompt
run_server.bat
```

### Option 2: Run Directly with Path
```powershell
python mujoco_server.py --models "C:\Users\Rohith\squarecube\mujoco_menagerie"
```

### Option 3: Run with Auto-Detection
```powershell
# The server will automatically find mujoco_menagerie
python mujoco_server.py
```

## What You Should See

When the server starts:
```
============================================
  🤖 MuJoCo Server for Windows/Linux/Mac
============================================
  ✅ Found MuJoCo Menagerie at: C:\Users\Rohith\squarecube\mujoco_menagerie
  Models Directory: C:\Users\Rohith\squarecube\mujoco_menagerie
  Models Found:     XX models
  Server Address:   http://localhost:8001
============================================
```

## Available Models

MuJoCo Menagerie includes high-quality models like:
- **Robots**: Franka Panda, UR5, Unitree Go1, etc.
- **Hands**: Shadow Hand, Allegro Hand
- **Quadrupeds**: ANYmal, Spot, etc.
- **Humanoids**: Various humanoid robots
- And many more!

## Using the Viewer

1. **Start Server**: Run one of the launcher scripts
2. **Open Browser**: Go to http://localhost:8001/mujoco_xml_loader_vfs.html
3. **Select Model**: Choose from dropdown (e.g., "franka_emika_panda")
4. **Select File**: Choose the XML file (e.g., "panda.xml" or "scene.xml")
5. **Load Model**: Click "Load Model"
6. **Simulate**: Click "▶ Simulate" to see physics

## Troubleshooting

### Models Not Showing?
Check that the path is correct:
```powershell
dir "C:\Users\Rohith\squarecube\mujoco_menagerie"
```

### Specific Model Path
If your models are elsewhere:
```powershell
python mujoco_server.py --models "D:\Your\Models\Path"
```

### Server Already Running?
Kill existing Python processes:
```powershell
Get-Process python | Stop-Process -Force
```

## File Structure

```
C:\Users\Rohith\
├── mujoco\build\bin\
│   ├── mujoco_server.py          # Main server
│   ├── mujoco_xml_loader_vfs.html # Viewer
│   ├── run_server.ps1            # PowerShell launcher
│   └── run_server.bat            # Batch launcher
│
└── squarecube\mujoco_menagerie\   # Your models
    ├── franka_emika_panda\
    ├── unitree_go1\
    ├── anymal_c\
    └── ... (many more models)
```

## Tips

- **Best Models to Try First**:
  - `franka_emika_panda/scene.xml` - Robot arm
  - `unitree_go1/scene.xml` - Quadruped robot
  - `shadow_hand/scene.xml` - Dexterous hand

- **Performance**: The Python MuJoCo renderer overlay shows at 60 FPS

- **Camera Controls**: Use mouse to rotate/zoom in the Three.js viewer

---

**Enjoy exploring MuJoCo Menagerie models!** 🤖
