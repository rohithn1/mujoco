#!/bin/bash

# MuJoCo WebAssembly Build Script for WSL
# Clean build script without backup - run backup_build_bin.sh first if needed

set -e

echo "============================================"
echo "  MuJoCo WebAssembly Build (WSL)"
echo "============================================"
echo ""

# Set paths
MUJOCO_ROOT="$(pwd)"
BUILD_DIR="${MUJOCO_ROOT}/build_wasm_render"

# Check if we're in WSL
if grep -qi microsoft /proc/version; then
    echo "✅ Running in WSL"
else
    echo "⚠️  Not WSL, but continuing..."
fi

# Check for Emscripten
if ! command -v emcc &> /dev/null; then
    echo "❌ Emscripten not found!"
    echo ""
    echo "Installing Emscripten..."
    
    EMSDK_DIR="$HOME/emsdk"
    
    if [ ! -d "$EMSDK_DIR" ]; then
        cd $HOME
        git clone https://github.com/emscripten-core/emsdk.git
        cd emsdk
        ./emsdk install latest
        ./emsdk activate latest
        echo "source $EMSDK_DIR/emsdk_env.sh" >> ~/.bashrc
    fi
    
    source "$EMSDK_DIR/emsdk_env.sh"
else
    echo "✅ Emscripten found"
    # Source emsdk_env if it exists
    [ -f "$HOME/emsdk/emsdk_env.sh" ] && source "$HOME/emsdk/emsdk_env.sh"
fi

# Check other tools
command -v cmake &> /dev/null || sudo apt-get install -y cmake
command -v make &> /dev/null || sudo apt-get install -y build-essential

cd "$MUJOCO_ROOT"

# Clean build directory
echo ""
echo "Preparing build directory..."
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

echo "Build directory: $BUILD_DIR"

# Configure with CMake
echo ""
echo "Configuring with CMake..."

EMCC_FLAGS="-s USE_WEBGL2=1 \
-s FULL_ES3=1 \
-s USE_GLFW=3 \
-s ALLOW_MEMORY_GROWTH=1 \
-s WASM=1 \
-s MODULARIZE=1 \
-s EXPORT_NAME='createMuJoCoModule' \
-s EXPORTED_RUNTIME_METHODS=['ccall','cwrap','FS','allocate','intArrayFromString','ALLOC_NORMAL','UTF8ToString','stringToUTF8','allocateUTF8'] \
-s FORCE_FILESYSTEM=1 \
-s MAX_WEBGL_VERSION=2 \
-s MIN_WEBGL_VERSION=2 \
-s TOTAL_MEMORY=268435456 \
-O2"

# Export all MuJoCo functions including rendering
EXPORT_FUNCS="_malloc,_free"
EXPORT_FUNCS="$EXPORT_FUNCS,_mj_loadXML,_mj_step,_mj_forward,_mj_makeData,_mj_resetData,_mj_deleteData,_mj_deleteModel"
EXPORT_FUNCS="$EXPORT_FUNCS,_mjr_defaultContext,_mjr_makeContext,_mjr_render,_mjr_freeContext"
EXPORT_FUNCS="$EXPORT_FUNCS,_mjv_defaultCamera,_mjv_defaultOption,_mjv_defaultScene,_mjv_updateScene,_mjv_moveCamera"

EMCC_FLAGS="$EMCC_FLAGS -s EXPORTED_FUNCTIONS='[$EXPORT_FUNCS]'"

emcmake cmake .. \
    -DCMAKE_BUILD_TYPE=Release \
    -DMUJOCO_BUILD_EXAMPLES=OFF \
    -DMUJOCO_BUILD_TESTS=OFF \
    -DMUJOCO_BUILD_SIMULATE=ON \
    -DCMAKE_CXX_FLAGS="$EMCC_FLAGS" \
    -DCMAKE_C_FLAGS="$EMCC_FLAGS" \
    -DCMAKE_EXE_LINKER_FLAGS="$EMCC_FLAGS"

# Build
echo ""
echo "Building (this will take 5-10 minutes)..."
NUM_CORES=$(nproc)
echo "Using $NUM_CORES cores..."

emmake make -j$NUM_CORES

echo ""
echo "Build complete! Looking for output files..."

# Find output files
WASM_FILE=$(find . -name "*.wasm" -type f | head -1)
JS_FILE=$(find . -name "*.js" -type f | grep -v CMake | head -1)

if [ -z "$WASM_FILE" ]; then
    echo "❌ No WASM file found!"
    exit 1
fi

echo "✅ Found: $WASM_FILE"
echo "✅ Found: $JS_FILE"

# Copy to build/bin
echo ""
echo "Copying to build/bin..."
mkdir -p "${MUJOCO_ROOT}/build/bin"

cp "$WASM_FILE" "${MUJOCO_ROOT}/build/bin/libmujoco.wasm"
cp "$JS_FILE" "${MUJOCO_ROOT}/build/bin/libmujoco.js"

# Create test file
cat > "${MUJOCO_ROOT}/build/bin/test_mujoco_wasm.html" << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>MuJoCo WASM Test</title>
    <style>
        body { font-family: Arial; padding: 20px; background: #1a1a1a; color: white; }
        button { padding: 10px 20px; margin: 5px; cursor: pointer; }
        #status { padding: 20px; background: #333; border-radius: 5px; margin: 20px 0; }
    </style>
</head>
<body>
    <h1>MuJoCo WebAssembly Test</h1>
    <div id="status">Loading...</div>
    <button onclick="testPhysics()">Test Physics</button>
    <button onclick="testRendering()">Test Rendering</button>
    
    <script>
        let Module;
        
        const script = document.createElement('script');
        script.src = './libmujoco.js';
        document.body.appendChild(script);
        
        script.onload = () => {
            createMuJoCoModule().then(m => {
                Module = m;
                const funcs = Object.keys(Module).filter(k => k.startsWith('_'));
                const mjFuncs = funcs.filter(k => k.startsWith('_mj'));
                const renderFuncs = funcs.filter(k => k.includes('mjr') || k.includes('mjv'));
                
                document.getElementById('status').innerHTML = 
                    `✅ Module loaded!<br>` +
                    `Total functions: ${funcs.length}<br>` +
                    `Physics functions: ${mjFuncs.length}<br>` +
                    `Render functions: ${renderFuncs.length}`;
                    
                console.log('All functions:', funcs);
            });
        };
        
        function testPhysics() {
            if (!Module) return;
            
            const xml = '<mujoco><worldbody><body><geom type="box" size="0.1 0.1 0.1"/></body></worldbody></mujoco>';
            const errorSize = 1000;
            const errorPtr = Module._malloc(errorSize);
            const xmlPtr = Module.allocateUTF8(xml);
            
            const model = Module._mj_loadXML(xmlPtr, 0, errorPtr, errorSize);
            if (model) {
                const data = Module._mj_makeData(model);
                Module._mj_step(model, data);
                alert('Physics test successful!');
                Module._mj_deleteData(data);
                Module._mj_deleteModel(model);
            } else {
                alert('Physics test failed: ' + Module.UTF8ToString(errorPtr));
            }
            
            Module._free(errorPtr);
            Module._free(xmlPtr);
        }
        
        function testRendering() {
            if (!Module._mjr_defaultContext) {
                alert('Rendering functions not available');
            } else {
                alert('Rendering functions found!');
            }
        }
    </script>
</body>
</html>
EOF

echo ""
echo "============================================"
echo "  ✅ BUILD SUCCESSFUL!"
echo "============================================"
echo ""
echo "📁 Output location:"
echo "   ${MUJOCO_ROOT}/build/bin/"
echo ""
echo "📦 Files created:"
echo "   • libmujoco.wasm"
echo "   • libmujoco.js"
echo "   • test_mujoco_wasm.html"
echo ""
echo "🌐 To test:"
echo "   cd build/bin"
echo "   python3 -m http.server 8000"
echo "   Open: http://localhost:8000/test_mujoco_wasm.html"
echo ""
echo "============================================"
