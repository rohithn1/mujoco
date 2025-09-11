# MuJoCo WebAssembly Build Instructions

## Your files are backed up! ✅

**Backup location:**
- WSL: `/home/rohith/c/mujoco/backup_build_bin_20250907_060900`
- Windows: `C:\Users\Rohith\mujoco\backup_build_bin_20250907_060900`

## Now build MuJoCo WebAssembly

Run the build script:
```bash
./build_mujoco_wasm.sh
```

## What the build script does:

1. **Checks/Installs Emscripten** if needed
2. **Creates** `build_wasm_render` directory
3. **Configures** with CMake + Emscripten flags
4. **Builds** MuJoCo with WebGL support (~5-10 minutes)
5. **Copies** output to `build/bin/`

## If build fails:

You can re-run the script anytime:
```bash
./build_mujoco_wasm.sh
```

It will:
- Clean the build directory
- Start fresh
- NOT backup files again (already done)

## After successful build:

Your `build/bin/` will have:
- `libmujoco.wasm` - New WebAssembly with rendering
- `libmujoco.js` - JavaScript interface  
- `test_mujoco_wasm.html` - Test page
- All your original files (safe in backup)

## To restore original files:

If you want to go back to original state:
```bash
cp -r backup_build_bin_20250907_060900/* build/bin/
```

## Test the build:

```bash
cd build/bin
python3 -m http.server 8000
```
Open: http://localhost:8000/test_mujoco_wasm.html

## Build flags used:

- WebGL 2.0 support
- OpenGL ES 3.0
- GLFW window management
- All MuJoCo physics functions
- MuJoCo rendering functions (mjr_*)
- MuJoCo visualization (mjv_*)
- 256MB initial memory
- O2 optimization
