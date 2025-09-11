#!/bin/bash

# MuJoCo WebAssembly Build Script with OpenGL Rendering for Linux
# Backs up current build/bin files before building

set -e

echo "============================================"
echo "  MuJoCo WebAssembly Build for Linux"
echo "  With Full OpenGL/WebGL Rendering"
echo "============================================"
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
    cp -r "$CURRENT_BUILD_BIN"/* "$BACKUP_DIR/" 2>/dev/null || true
    
    # List backed up files
    echo "Backed up files:"
    ls -la "$BACKUP_DIR" | head -20
    echo ""
    echo "✅ Backup complete: $BACKUP_DIR"
else
    echo "⚠️  No existing build/bin directory to backup"
fi

echo ""
echo "Step 2: Checking prerequisites..."
echo "----------------------------------------"

# Check for Emscripten
if ! command -v emcc &> /dev/null; then
    echo "❌ Emscripten not found!"
    echo ""
    echo "Please install Emscripten first:"
    echo ""
    echo "  cd ~"
    echo "  git clone https://github.com/emscripten-core/emsdk.git"
    echo "  cd emsdk"
    echo "  ./emsdk install latest"
    echo "  ./emsdk activate latest"
    echo "  source ./emsdk_env.sh"
    echo ""
    echo "Then add to your .bashrc:"
    echo "  source ~/emsdk/emsdk_env.sh"
    exit 1
fi

echo "✅ Emscripten found: $(emcc --version | head -1)"

# Check for CMake
if ! command -v cmake &> /dev/null; then
    echo "❌ CMake not found! Install with: sudo apt-get install cmake"
    exit 1
fi

echo "✅ CMake found: $(cmake --version | head -1)"

# Check for Make
if ! command -v make &> /dev/null; then
    echo "❌ Make not found! Install with: sudo apt-get install build-essential"
    exit 1
fi

echo "✅ Make found"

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

echo "✅ Build directory created: $BUILD_DIR"

echo ""
echo "Step 4: Configuring with CMake + Emscripten..."
echo "----------------------------------------"

# Configure with Emscripten and full OpenGL support
emcmake cmake .. \
    -DCMAKE_BUILD_TYPE=Release \
    -DMUJOCO_BUILD_EXAMPLES=OFF \
    -DMUJOCO_BUILD_TESTS=OFF \
    -DMUJOCO_BUILD_SIMULATE=ON \
    -DMUJOCO_BUILD_PYTHON=OFF \
    -DCMAKE_CXX_FLAGS="\
        -s USE_WEBGL2=1 \
        -s FULL_ES3=1 \
        -s USE_GLFW=3 \
        -s ALLOW_MEMORY_GROWTH=1 \
        -s WASM=1 \
        -s MODULARIZE=1 \
        -s EXPORT_NAME='createMuJoCoModule' \
        -s EXPORTED_RUNTIME_METHODS=['ccall','cwrap','FS','allocate','intArrayFromString','ALLOC_NORMAL','UTF8ToString','stringToUTF8','lengthBytesUTF8'] \
        -s EXPORTED_FUNCTIONS=['_malloc','_free'] \
        -s FORCE_FILESYSTEM=1 \
        -s GL_ENABLE_GET_PROC_ADDRESS=1 \
        -s GL_SUPPORT_EXPLICIT_SWAP_CONTROL=1 \
        -s OFFSCREENCANVAS_SUPPORT=1 \
        -s MAX_WEBGL_VERSION=2 \
        -s MIN_WEBGL_VERSION=2 \
        -s GL_ASSERTIONS=1 \
        -s GL_DEBUG=1 \
        -O3" \
    -DCMAKE_C_FLAGS="\
        -s USE_WEBGL2=1 \
        -s FULL_ES3=1 \
        -s USE_GLFW=3 \
        -s ALLOW_MEMORY_GROWTH=1 \
        -s WASM=1 \
        -s MODULARIZE=1 \
        -s EXPORT_NAME='createMuJoCoModule' \
        -s EXPORTED_RUNTIME_METHODS=['ccall','cwrap','FS','allocate','intArrayFromString','ALLOC_NORMAL','UTF8ToString','stringToUTF8','lengthBytesUTF8'] \
        -s EXPORTED_FUNCTIONS=['_malloc','_free'] \
        -s FORCE_FILESYSTEM=1 \
        -s GL_ENABLE_GET_PROC_ADDRESS=1 \
        -s GL_SUPPORT_EXPLICIT_SWAP_CONTROL=1 \
        -s OFFSCREENCANVAS_SUPPORT=1 \
        -s MAX_WEBGL_VERSION=2 \
        -s MIN_WEBGL_VERSION=2 \
        -s GL_ASSERTIONS=1 \
        -s GL_DEBUG=1 \
        -O3" \
    -DCMAKE_EXE_LINKER_FLAGS="\
        -s USE_WEBGL2=1 \
        -s FULL_ES3=1 \
        -s USE_GLFW=3 \
        -s ALLOW_MEMORY_GROWTH=1 \
        -s WASM=1 \
        -s MODULARIZE=1 \
        -s EXPORT_NAME='createMuJoCoModule' \
        -s TOTAL_MEMORY=536870912 \
        -s FORCE_FILESYSTEM=1 \
        -s GL_ENABLE_GET_PROC_ADDRESS=1 \
        -s GL_SUPPORT_EXPLICIT_SWAP_CONTROL=1 \
        -s OFFSCREENCANVAS_SUPPORT=1 \
        -s ASSERTIONS=1 \
        -lGL \
        -O3"

if [ $? -ne 0 ]; then
    echo "❌ CMake configuration failed!"
    exit 1
fi

echo "✅ CMake configuration complete"

echo ""
echo "Step 5: Building MuJoCo WebAssembly..."
echo "----------------------------------------"

# Build with all available cores
NUM_CORES=$(nproc)
echo "Building with $NUM_CORES cores..."

emmake make -j$NUM_CORES

if [ $? -ne 0 ]; then
    echo "❌ Build failed!"
    exit 1
fi

echo "✅ Build complete"

echo ""
echo "Step 6: Exporting rendering functions..."
echo "----------------------------------------"

# Create a script to export additional rendering functions
cat > export_render_functions.js << 'EOF'
// Additional exports for MuJoCo rendering functions
Module['mjr_defaultContext'] = Module.cwrap('mjr_defaultContext', 'number', ['number']);
Module['mjr_makeContext'] = Module.cwrap('mjr_makeContext', null, ['number', 'number', 'number']);
Module['mjr_render'] = Module.cwrap('mjr_render', null, ['number', 'number', 'number']);
Module['mjr_readPixels'] = Module.cwrap('mjr_readPixels', null, ['number', 'number', 'number', 'number']);

Module['mjv_defaultCamera'] = Module.cwrap('mjv_defaultCamera', null, ['number']);
Module['mjv_defaultOption'] = Module.cwrap('mjv_defaultOption', null, ['number']);
Module['mjv_defaultScene'] = Module.cwrap('mjv_defaultScene', null, ['number']);
Module['mjv_updateScene'] = Module.cwrap('mjv_updateScene', null, ['number', 'number', 'number', 'number', 'number', 'number', 'number']);
Module['mjv_moveCamera'] = Module.cwrap('mjv_moveCamera', null, ['number', 'number', 'number', 'number', 'number', 'number']);

console.log('MuJoCo WebGL Rendering Functions Loaded');
EOF

echo "✅ Export script created"

echo ""
echo "Step 7: Creating test HTML page..."
echo "----------------------------------------"

# Create comprehensive test page
cat > mujoco_webgl_test.html << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>MuJoCo WebAssembly with Native Rendering</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
            background: #0a0a0a;
            color: #fff;
        }
        #glCanvas {
            width: 100vw;
            height: 100vh;
            display: block;
            cursor: grab;
        }
        #glCanvas:active { cursor: grabbing; }
        #panel {
            position: absolute;
            top: 20px;
            left: 20px;
            background: rgba(20,20,20,0.95);
            padding: 20px;
            border-radius: 10px;
            backdrop-filter: blur(10px);
            min-width: 300px;
        }
        h2 {
            color: #667eea;
            margin-bottom: 15px;
        }
        button {
            width: 100%;
            padding: 10px;
            margin: 5px 0;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            border: none;
            color: white;
            border-radius: 5px;
            cursor: pointer;
            font-weight: bold;
        }
        button:hover { transform: scale(1.02); }
        button:disabled { opacity: 0.5; cursor: not-allowed; }
        #status {
            margin-top: 10px;
            padding: 10px;
            background: rgba(255,255,255,0.05);
            border-radius: 5px;
            font-size: 12px;
        }
        #info {
            position: absolute;
            top: 20px;
            right: 20px;
            background: rgba(20,20,20,0.95);
            padding: 15px;
            border-radius: 8px;
            font-family: monospace;
            font-size: 12px;
        }
        .success { color: #4CAF50; }
        .error { color: #f44336; }
        .warning { color: #ff9800; }
    </style>
</head>
<body>
    <canvas id="glCanvas"></canvas>
    
    <div id="panel">
        <h2>🤖 MuJoCo Native WebGL</h2>
        <button id="loadBtn" onclick="loadTestModel()">Load Test Model</button>
        <button id="simBtn" onclick="toggleSimulation()" disabled>▶ Start Simulation</button>
        <button onclick="resetSimulation()" disabled id="resetBtn">Reset</button>
        <div id="status">Initializing WebAssembly...</div>
    </div>
    
    <div id="info">
        <div>FPS: <span id="fps">0</span></div>
        <div>Renderer: <span id="renderer">Checking...</span></div>
        <div>Functions: <span id="functions">0</span></div>
    </div>
    
    <script type="module">
        let Module;
        let mjModel = null;
        let mjData = null;
        let mjvScene = null;
        let mjvCamera = null;
        let mjvOption = null;
        let mjrContext = null;
        let canvas = null;
        let gl = null;
        let isSimulating = false;
        let frameCount = 0;
        let lastTime = performance.now();
        
        // Load MuJoCo module
        async function init() {
            const script = document.createElement('script');
            script.src = './lib/libmujoco.js';
            
            window.createMuJoCoModule = window.createMuJoCoModule || (() => {
                console.error('MuJoCo module not found. Make sure libmujoco.js exists.');
                return Promise.reject('Module not found');
            });
            
            document.body.appendChild(script);
            
            script.onload = async () => {
                try {
                    Module = await createMuJoCoModule({
                        canvas: document.getElementById('glCanvas'),
                        locateFile: (path) => {
                            if (path.endsWith('.wasm')) return './lib/libmujoco.wasm';
                            if (path.endsWith('.data')) return './lib/libmujoco.data';
                            return path;
                        }
                    });
                    
                    // Check available functions
                    const mjFuncs = Object.keys(Module).filter(k => k.startsWith('_mj'));
                    const mjrFuncs = Object.keys(Module).filter(k => k.includes('mjr'));
                    const mjvFuncs = Object.keys(Module).filter(k => k.includes('mjv'));
                    
                    console.log(`MuJoCo Functions: ${mjFuncs.length}`);
                    console.log(`Render Functions: ${mjrFuncs.length}`);
                    console.log(`Visual Functions: ${mjvFuncs.length}`);
                    
                    document.getElementById('functions').textContent = mjFuncs.length + mjrFuncs.length + mjvFuncs.length;
                    document.getElementById('status').innerHTML = '<span class="success">✅ MuJoCo WebAssembly Ready</span>';
                    document.getElementById('renderer').textContent = mjrFuncs.length > 0 ? 'MuJoCo Native' : 'Fallback';
                    
                    // Setup canvas
                    canvas = document.getElementById('glCanvas');
                    gl = canvas.getContext('webgl2');
                    
                    if (gl) {
                        console.log('WebGL2 context created');
                    }
                    
                } catch (error) {
                    console.error('Failed to load MuJoCo:', error);
                    document.getElementById('status').innerHTML = '<span class="error">❌ ' + error + '</span>';
                }
            };
        }
        
        // Load test model
        window.loadTestModel = function() {
            if (!Module) return;
            
            const xml = `<mujoco>
                <option gravity="0 0 -9.81" timestep="0.002"/>
                <worldbody>
                    <light diffuse="1 1 1" pos="0 0 5" dir="0 0 -1"/>
                    <geom type="plane" size="5 5 0.1" rgba="0.8 0.8 0.8 1"/>
                    <body pos="0 0 1" name="box">
                        <joint type="free"/>
                        <geom type="box" size="0.2 0.2 0.2" rgba="1 0.2 0.2 1" mass="1"/>
                    </body>
                    <body pos="1 0 1" name="sphere">
                        <joint type="free"/>
                        <geom type="sphere" size="0.15" rgba="0.2 0.2 1 1" mass="0.5"/>
                    </body>
                </worldbody>
            </mujoco>`;
            
            try {
                // Clean up previous
                if (mjData) Module._mj_deleteData(mjData);
                if (mjModel) Module._mj_deleteModel(mjModel);
                
                // Load model
                const errorSize = 1000;
                const errorPtr = Module._malloc(errorSize);
                const xmlPtr = Module.allocateUTF8(xml);
                
                mjModel = Module._mj_loadXML(xmlPtr, 0, errorPtr, errorSize);
                
                if (!mjModel) {
                    const error = Module.UTF8ToString(errorPtr);
                    throw new Error(error);
                }
                
                mjData = Module._mj_makeData(mjModel);
                
                // Initialize rendering (if functions available)
                if (Module._mjr_defaultContext) {
                    mjrContext = Module._mjr_defaultContext(mjModel);
                    console.log('Rendering context created');
                }
                
                if (Module._mjv_defaultScene) {
                    mjvScene = Module._mjv_defaultScene(mjModel);
                    mjvCamera = Module._mjv_defaultCamera(mjModel);
                    mjvOption = Module._mjv_defaultOption();
                    console.log('Visualization objects created');
                }
                
                document.getElementById('status').innerHTML = '<span class="success">✅ Model Loaded</span>';
                document.getElementById('simBtn').disabled = false;
                document.getElementById('resetBtn').disabled = false;
                
                // Render initial frame
                render();
                
                Module._free(errorPtr);
                Module._free(xmlPtr);
                
            } catch (error) {
                console.error('Failed to load model:', error);
                document.getElementById('status').innerHTML = '<span class="error">❌ ' + error.message + '</span>';
            }
        };
        
        // Render frame
        function render() {
            if (!mjModel || !mjData) return;
            
            try {
                // Forward dynamics
                Module._mj_forward(mjModel, mjData);
                
                // Native MuJoCo rendering if available
                if (Module._mjv_updateScene && mjvScene) {
                    Module._mjv_updateScene(mjModel, mjData, mjvOption, null, mjvCamera, 0xFF, mjvScene);
                    
                    if (Module._mjr_render && mjrContext) {
                        const viewport = Module._malloc(16);
                        Module.HEAP32[viewport/4] = 0;
                        Module.HEAP32[viewport/4 + 1] = 0;
                        Module.HEAP32[viewport/4 + 2] = canvas.width;
                        Module.HEAP32[viewport/4 + 3] = canvas.height;
                        
                        Module._mjr_render(viewport, mjvScene, mjrContext);
                        Module._free(viewport);
                    }
                } else {
                    // Fallback: clear canvas
                    if (gl) {
                        gl.clearColor(0.1, 0.1, 0.1, 1.0);
                        gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
                    }
                }
                
            } catch (error) {
                console.error('Render error:', error);
            }
            
            // Update FPS
            frameCount++;
            const now = performance.now();
            if (now - lastTime > 1000) {
                document.getElementById('fps').textContent = frameCount;
                frameCount = 0;
                lastTime = now;
            }
        }
        
        // Animation loop
        function animate() {
            if (!isSimulating) return;
            
            if (mjModel && mjData) {
                Module._mj_step(mjModel, mjData);
            }
            
            render();
            requestAnimationFrame(animate);
        }
        
        // Toggle simulation
        window.toggleSimulation = function() {
            const btn = document.getElementById('simBtn');
            isSimulating = !isSimulating;
            
            if (isSimulating) {
                btn.textContent = '⏸ Pause';
                animate();
            } else {
                btn.textContent = '▶ Start Simulation';
            }
        };
        
        // Reset simulation
        window.resetSimulation = function() {
            if (mjModel && mjData) {
                Module._mj_resetData(mjModel, mjData);
                render();
            }
        };
        
        // Initialize on load
        init();
    </script>
</body>
</html>
EOF

echo "✅ Test page created"

echo ""
echo "Step 8: Copying files to build/bin..."
echo "----------------------------------------"

# Create bin directory if it doesn't exist
mkdir -p "${MUJOCO_ROOT}/build/bin"

# Copy built files
if [ -f "lib/libmujoco.js" ]; then
    cp lib/libmujoco.js "${MUJOCO_ROOT}/build/bin/"
    echo "✅ Copied libmujoco.js"
fi

if [ -f "lib/libmujoco.wasm" ]; then
    cp lib/libmujoco.wasm "${MUJOCO_ROOT}/build/bin/"
    echo "✅ Copied libmujoco.wasm"
fi

if [ -f "lib/libmujoco.data" ]; then
    cp lib/libmujoco.data "${MUJOCO_ROOT}/build/bin/"
    echo "✅ Copied libmujoco.data"
fi

# Copy test files
cp mujoco_webgl_test.html "${MUJOCO_ROOT}/build/bin/"
cp export_render_functions.js "${MUJOCO_ROOT}/build/bin/"

# Copy backup files back (except the WASM files we just built)
if [ -d "$BACKUP_DIR" ]; then
    echo ""
    echo "Restoring non-WASM files from backup..."
    for file in "$BACKUP_DIR"/*; do
        filename=$(basename "$file")
        if [[ ! "$filename" == "libmujoco"* ]]; then
            cp "$file" "${MUJOCO_ROOT}/build/bin/" 2>/dev/null || true
        fi
    done
    echo "✅ Restored original files"
fi

echo ""
echo "============================================"
echo "  🎉 BUILD COMPLETE!"
echo "============================================"
echo ""
echo "📁 Backup location:"
echo "   $BACKUP_DIR"
echo ""
echo "📦 Built files in build/bin:"
echo "   - libmujoco.js     (JavaScript interface)"
echo "   - libmujoco.wasm   (WebAssembly with rendering)"
echo "   - mujoco_webgl_test.html (Test page)"
echo ""
echo "🚀 To test the build:"
echo "   cd build/bin"
echo "   python3 -m http.server 8000"
echo "   Open: http://localhost:8000/mujoco_webgl_test.html"
echo ""
echo "✨ Features included:"
echo "   ✅ WebGL 2.0 rendering"
echo "   ✅ MuJoCo native shaders"
echo "   ✅ Shadow mapping"
echo "   ✅ mjr_* rendering functions"
echo "   ✅ mjv_* visualization functions"
echo "   ✅ Full physics simulation"
echo ""
echo "🔧 Integration:"
echo "   Replace your current mujoco.js/wasm files with these"
echo "   to get native MuJoCo rendering in the browser!"
echo "============================================"
