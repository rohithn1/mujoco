#!/bin/bash

# MuJoCo WebAssembly Build Script for WSL (Windows Subsystem for Linux)
# With Full OpenGL/WebGL Rendering Support
# Backs up current build/bin files before building

set -e

echo "============================================"
echo "  MuJoCo WebAssembly Build for WSL"
echo "  With Full OpenGL/WebGL Rendering"
echo "============================================"
echo ""

# Detect WSL and show Windows path
if grep -qi microsoft /proc/version; then
    echo "✅ Running in WSL"
    WINDOWS_PATH=$(wslpath -w "$(pwd)")
    echo "📁 Windows path: $WINDOWS_PATH"
else
    echo "⚠️  Not running in WSL, but continuing anyway..."
fi

echo ""

# Set paths
MUJOCO_ROOT="$(pwd)"
BACKUP_DIR="${MUJOCO_ROOT}/backup_build_bin_$(date +%Y%m%d_%H%M%S)"
BUILD_DIR="${MUJOCO_ROOT}/build_wasm_render"
CURRENT_BUILD_BIN="${MUJOCO_ROOT}/build/bin"

# Step 1: Backup current build/bin files
echo "Step 1: Backing up current build/bin files..."
echo "----------------------------------------"

if [ -d "$CURRENT_BUILD_BIN" ]; then
    echo "Creating backup at: $BACKUP_DIR"
    mkdir -p "$BACKUP_DIR"
    
    # Copy all files from build/bin to backup
    cp -r "$CURRENT_BUILD_BIN"/* "$BACKUP_DIR/" 2>/dev/null || true
    
    # Count backed up files
    FILE_COUNT=$(find "$BACKUP_DIR" -type f | wc -l)
    echo "✅ Backed up $FILE_COUNT files to backup directory"
    
    # Show some of the important files
    echo ""
    echo "Important files backed up:"
    ls -lh "$BACKUP_DIR"/*.html 2>/dev/null | head -5 || true
    ls -lh "$BACKUP_DIR"/*.py 2>/dev/null | head -5 || true
else
    echo "⚠️  No existing build/bin directory to backup"
fi

echo ""
echo "Step 2: Installing/Checking Emscripten..."
echo "----------------------------------------"

# Check if Emscripten is installed
if ! command -v emcc &> /dev/null; then
    echo "📦 Emscripten not found. Installing in WSL..."
    echo ""
    
    # Install to home directory
    EMSDK_DIR="$HOME/emsdk"
    
    if [ ! -d "$EMSDK_DIR" ]; then
        echo "Cloning Emscripten SDK..."
        cd $HOME
        git clone https://github.com/emscripten-core/emsdk.git
        cd emsdk
        
        echo "Installing latest Emscripten..."
        ./emsdk install latest
        ./emsdk activate latest
        
        echo "Adding to shell environment..."
        echo "source $EMSDK_DIR/emsdk_env.sh" >> ~/.bashrc
    fi
    
    # Source for current session
    source "$EMSDK_DIR/emsdk_env.sh"
    
    if command -v emcc &> /dev/null; then
        echo "✅ Emscripten installed successfully"
    else
        echo "❌ Failed to install Emscripten"
        exit 1
    fi
else
    echo "✅ Emscripten found: $(emcc --version | head -1)"
    
    # Make sure emsdk_env is sourced
    if [ -f "$HOME/emsdk/emsdk_env.sh" ]; then
        source "$HOME/emsdk/emsdk_env.sh"
    fi
fi

# Check other prerequisites
echo ""
echo "Checking other prerequisites..."

# Install cmake if needed
if ! command -v cmake &> /dev/null; then
    echo "Installing CMake..."
    sudo apt-get update
    sudo apt-get install -y cmake
fi
echo "✅ CMake: $(cmake --version | head -1)"

# Install build-essential if needed
if ! command -v make &> /dev/null; then
    echo "Installing build tools..."
    sudo apt-get install -y build-essential
fi
echo "✅ Make: $(make --version | head -1)"

# Install Python if needed (for test server)
if ! command -v python3 &> /dev/null; then
    echo "Installing Python 3..."
    sudo apt-get install -y python3
fi
echo "✅ Python: $(python3 --version)"

cd "$MUJOCO_ROOT"

echo ""
echo "Step 3: Preparing build directory..."
echo "----------------------------------------"

# Clean and create build directory
if [ -d "$BUILD_DIR" ]; then
    echo "Cleaning previous build..."
    rm -rf "$BUILD_DIR"
fi

mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

echo "✅ Build directory created"
echo "   WSL path: $BUILD_DIR"
if command -v wslpath &> /dev/null; then
    echo "   Windows path: $(wslpath -w "$BUILD_DIR")"
fi

echo ""
echo "Step 4: Configuring with CMake + Emscripten..."
echo "----------------------------------------"

# Configure with Emscripten - optimized for WSL
EMCC_FLAGS="-s USE_WEBGL2=1 \
-s FULL_ES3=1 \
-s USE_GLFW=3 \
-s ALLOW_MEMORY_GROWTH=1 \
-s WASM=1 \
-s MODULARIZE=1 \
-s EXPORT_NAME='createMuJoCoModule' \
-s EXPORTED_RUNTIME_METHODS=['ccall','cwrap','FS','allocate','intArrayFromString','ALLOC_NORMAL','UTF8ToString','stringToUTF8','lengthBytesUTF8','allocateUTF8'] \
-s EXPORTED_FUNCTIONS=['_malloc','_free','_mj_loadXML','_mj_step','_mj_forward','_mj_makeData','_mj_resetData','_mj_deleteData','_mj_deleteModel'] \
-s FORCE_FILESYSTEM=1 \
-s GL_ENABLE_GET_PROC_ADDRESS=1 \
-s MAX_WEBGL_VERSION=2 \
-s MIN_WEBGL_VERSION=2 \
-s TOTAL_MEMORY=536870912 \
-O2"

# Add rendering functions to export
EMCC_FLAGS="$EMCC_FLAGS \
-s EXPORTED_FUNCTIONS=['_malloc','_free','_mj_loadXML','_mj_step','_mj_forward','_mj_makeData','_mj_resetData','_mj_deleteData','_mj_deleteModel','_mjr_defaultContext','_mjr_makeContext','_mjr_render','_mjr_readPixels','_mjv_defaultCamera','_mjv_defaultOption','_mjv_defaultScene','_mjv_updateScene','_mjv_moveCamera']"

echo "Running emcmake..."
emcmake cmake .. \
    -DCMAKE_BUILD_TYPE=Release \
    -DMUJOCO_BUILD_EXAMPLES=OFF \
    -DMUJOCO_BUILD_TESTS=OFF \
    -DMUJOCO_BUILD_SIMULATE=ON \
    -DMUJOCO_BUILD_PYTHON=OFF \
    -DCMAKE_CXX_FLAGS="$EMCC_FLAGS" \
    -DCMAKE_C_FLAGS="$EMCC_FLAGS" \
    -DCMAKE_EXE_LINKER_FLAGS="$EMCC_FLAGS"

if [ $? -ne 0 ]; then
    echo "❌ CMake configuration failed!"
    echo "   This might be due to missing dependencies."
    echo "   Try: sudo apt-get install libgl1-mesa-dev libglu1-mesa-dev"
    exit 1
fi

echo "✅ CMake configuration complete"

echo ""
echo "Step 5: Building MuJoCo WebAssembly..."
echo "----------------------------------------"

# Build with available cores
NUM_CORES=$(nproc)
echo "Building with $NUM_CORES cores..."
echo "This may take 5-10 minutes..."

emmake make -j$NUM_CORES

if [ $? -ne 0 ]; then
    echo "❌ Build failed!"
    echo "   Check the error messages above."
    exit 1
fi

echo "✅ Build complete!"

echo ""
echo "Step 6: Setting up build output..."
echo "----------------------------------------"

# Find the actual output files
echo "Looking for built files..."

# Common locations for the built files
WASM_FILE=""
JS_FILE=""

# Check different possible locations
for dir in "lib" "bin" "." "src"; do
    if [ -f "$dir/libmujoco.wasm" ]; then
        WASM_FILE="$dir/libmujoco.wasm"
        JS_FILE="$dir/libmujoco.js"
        echo "✅ Found WASM in $dir/"
        break
    fi
done

# If not found, look for any .wasm file
if [ -z "$WASM_FILE" ]; then
    WASM_FILE=$(find . -name "*.wasm" -type f | head -1)
    JS_FILE=$(find . -name "*.js" -type f | head -1)
fi

if [ -z "$WASM_FILE" ]; then
    echo "⚠️  Warning: Could not find .wasm file"
    echo "   Build might have failed silently"
else
    echo "✅ Found WASM: $WASM_FILE"
    echo "✅ Found JS: $JS_FILE"
fi

echo ""
echo "Step 7: Creating test page..."
echo "----------------------------------------"

# Create test HTML that works in WSL
cat > mujoco_wsl_test.html << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>MuJoCo WebAssembly - WSL Build</title>
    <style>
        * { margin: 0; padding: 0; }
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #1e3c72 0%, #2a5298 100%);
            color: white;
            display: flex;
            justify-content: center;
            align-items: center;
            min-height: 100vh;
        }
        .container {
            text-align: center;
            padding: 40px;
            background: rgba(255,255,255,0.1);
            border-radius: 20px;
            backdrop-filter: blur(10px);
        }
        h1 {
            margin-bottom: 20px;
            font-size: 2.5em;
        }
        .status {
            padding: 20px;
            background: rgba(0,0,0,0.3);
            border-radius: 10px;
            margin: 20px 0;
        }
        button {
            padding: 15px 30px;
            font-size: 16px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            border: none;
            color: white;
            border-radius: 50px;
            cursor: pointer;
            margin: 10px;
            transition: transform 0.2s;
        }
        button:hover {
            transform: scale(1.05);
        }
        button:disabled {
            opacity: 0.5;
            cursor: not-allowed;
        }
        #canvas {
            border: 2px solid #667eea;
            border-radius: 10px;
            margin: 20px auto;
            display: block;
            max-width: 90%;
        }
        .info {
            margin-top: 20px;
            padding: 15px;
            background: rgba(0,0,0,0.2);
            border-radius: 10px;
            font-family: monospace;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>🤖 MuJoCo WebAssembly</h1>
        <h2>Built in WSL</h2>
        
        <div class="status" id="status">
            Initializing...
        </div>
        
        <canvas id="canvas" width="800" height="600"></canvas>
        
        <div>
            <button onclick="loadModel()" id="loadBtn">Load Test Model</button>
            <button onclick="startSim()" id="simBtn" disabled>Start Simulation</button>
            <button onclick="resetSim()" disabled id="resetBtn">Reset</button>
        </div>
        
        <div class="info" id="info">
            <div>Status: <span id="moduleStatus">Loading WASM...</span></div>
            <div>Functions: <span id="funcCount">0</span></div>
            <div>Render: <span id="renderStatus">Checking...</span></div>
        </div>
    </div>
    
    <script>
        let Module = null;
        let mjModel = null;
        let mjData = null;
        
        // Initialize module
        const script = document.createElement('script');
        script.src = './libmujoco.js';
        document.body.appendChild(script);
        
        script.onload = () => {
            if (typeof createMuJoCoModule !== 'undefined') {
                createMuJoCoModule({
                    locateFile: (path) => {
                        console.log('Loading:', path);
                        if (path.endsWith('.wasm')) return './libmujoco.wasm';
                        return path;
                    }
                }).then(module => {
                    Module = module;
                    console.log('MuJoCo Module loaded!');
                    
                    // Check functions
                    const allFuncs = Object.keys(Module).filter(k => k.startsWith('_'));
                    const mjFuncs = allFuncs.filter(k => k.startsWith('_mj'));
                    const renderFuncs = allFuncs.filter(k => k.includes('mjr'));
                    const visFuncs = allFuncs.filter(k => k.includes('mjv'));
                    
                    document.getElementById('moduleStatus').textContent = 'Ready';
                    document.getElementById('funcCount').textContent = allFuncs.length;
                    document.getElementById('renderStatus').textContent = 
                        renderFuncs.length > 0 ? 'Native MuJoCo' : 'Basic Only';
                    
                    document.getElementById('status').innerHTML = 
                        '<strong>✅ MuJoCo WebAssembly Ready!</strong><br>' +
                        `Physics: ${mjFuncs.length} functions<br>` +
                        `Rendering: ${renderFuncs.length} functions<br>` +
                        `Visualization: ${visFuncs.length} functions`;
                    
                    console.log('Available functions:', allFuncs);
                }).catch(err => {
                    console.error('Failed to load module:', err);
                    document.getElementById('status').textContent = 'Error: ' + err;
                });
            } else {
                document.getElementById('status').textContent = 'Error: Module not found';
            }
        };
        
        script.onerror = () => {
            document.getElementById('status').textContent = 'Error: Failed to load libmujoco.js';
        };
        
        // Load model function
        function loadModel() {
            if (!Module) {
                alert('Module not loaded yet');
                return;
            }
            
            const xml = `<mujoco>
                <worldbody>
                    <light diffuse="1 1 1" pos="0 0 3"/>
                    <geom type="plane" size="2 2 0.1" rgba="0.8 0.9 0.8 1"/>
                    <body pos="0 0 1">
                        <joint type="free"/>
                        <geom type="box" size="0.2 0.2 0.2" rgba="1 0 0 1"/>
                    </body>
                </worldbody>
            </mujoco>`;
            
            const errorSize = 1000;
            const errorPtr = Module._malloc(errorSize);
            const xmlPtr = Module.allocateUTF8(xml);
            
            mjModel = Module._mj_loadXML(xmlPtr, 0, errorPtr, errorSize);
            
            if (mjModel) {
                mjData = Module._mj_makeData(mjModel);
                document.getElementById('simBtn').disabled = false;
                document.getElementById('resetBtn').disabled = false;
                document.getElementById('status').innerHTML += '<br><strong>Model loaded!</strong>';
            } else {
                const error = Module.UTF8ToString(errorPtr);
                alert('Failed to load model: ' + error);
            }
            
            Module._free(errorPtr);
            Module._free(xmlPtr);
        }
        
        // Simulation functions
        function startSim() {
            if (!mjModel || !mjData) return;
            
            const btn = document.getElementById('simBtn');
            btn.textContent = 'Simulating...';
            
            // Simple simulation loop
            let steps = 0;
            const interval = setInterval(() => {
                Module._mj_step(mjModel, mjData);
                steps++;
                
                if (steps > 100) {
                    clearInterval(interval);
                    btn.textContent = 'Start Simulation';
                    document.getElementById('status').innerHTML += '<br>Completed 100 steps';
                }
            }, 16); // ~60 FPS
        }
        
        function resetSim() {
            if (!mjModel || !mjData) return;
            Module._mj_resetData(mjModel, mjData);
            document.getElementById('status').innerHTML += '<br>Simulation reset';
        }
    </script>
</body>
</html>
EOF

echo "✅ Test page created"

echo ""
echo "Step 8: Copying files to build/bin..."
echo "----------------------------------------"

# Ensure build/bin exists
mkdir -p "${MUJOCO_ROOT}/build/bin"

# Copy WASM files if found
if [ -n "$WASM_FILE" ] && [ -f "$WASM_FILE" ]; then
    cp "$WASM_FILE" "${MUJOCO_ROOT}/build/bin/libmujoco.wasm"
    cp "$JS_FILE" "${MUJOCO_ROOT}/build/bin/libmujoco.js"
    echo "✅ Copied WASM files to build/bin"
fi

# Copy test page
cp mujoco_wsl_test.html "${MUJOCO_ROOT}/build/bin/"

# Restore backed up files (except WASM)
if [ -d "$BACKUP_DIR" ]; then
    echo ""
    echo "Restoring original files from backup..."
    for file in "$BACKUP_DIR"/*; do
        filename=$(basename "$file")
        if [[ ! "$filename" == "libmujoco"* ]] && [[ ! "$filename" == "mujoco_wsl_test.html" ]]; then
            cp -f "$file" "${MUJOCO_ROOT}/build/bin/" 2>/dev/null || true
        fi
    done
    echo "✅ Original files restored"
fi

echo ""
echo "============================================"
echo "  🎉 BUILD COMPLETE FOR WSL!"
echo "============================================"
echo ""
echo "📁 File Locations:"
echo "   WSL path: ${MUJOCO_ROOT}/build/bin/"
if command -v wslpath &> /dev/null; then
    echo "   Windows path: $(wslpath -w "${MUJOCO_ROOT}/build/bin/")"
fi
echo ""
echo "📦 Files created:"
echo "   • libmujoco.wasm - WebAssembly binary"
echo "   • libmujoco.js - JavaScript interface"
echo "   • mujoco_wsl_test.html - Test page"
echo ""
echo "🌐 To test in browser:"
echo "   1. cd ${MUJOCO_ROOT}/build/bin"
echo "   2. python3 -m http.server 8000"
echo "   3. Open in Windows browser: http://localhost:8000/mujoco_wsl_test.html"
echo ""
echo "📝 Your original files are backed up in:"
echo "   $BACKUP_DIR"
echo ""
echo "✨ This build includes:"
if [ -n "$WASM_FILE" ]; then
    echo "   ✅ Physics simulation (mj_* functions)"
    echo "   ✅ WebGL 2.0 support"
    echo "   🔄 Rendering functions (if available in build)"
else
    echo "   ⚠️  Build completed but WASM file location uncertain"
    echo "   Check the build_wasm_render directory for output files"
fi
echo "============================================"
