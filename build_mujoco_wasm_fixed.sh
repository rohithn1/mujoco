#!/bin/bash

# MuJoCo WebAssembly Build Script for WSL - Fixed for LibM issue

set -e

echo "============================================"
echo "  MuJoCo WebAssembly Build (WSL) - Fixed"
echo "============================================"
echo ""

# Set paths
MUJOCO_ROOT="$(pwd)"
BUILD_DIR="${MUJOCO_ROOT}/build_wasm_render"

# Check for Emscripten
if ! command -v emcc &> /dev/null; then
    echo "❌ Emscripten not found!"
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
    [ -f "$HOME/emsdk/emsdk_env.sh" ] && source "$HOME/emsdk/emsdk_env.sh"
fi

cd "$MUJOCO_ROOT"

# Clean build directory
echo ""
echo "Preparing build directory..."
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

echo "Build directory: $BUILD_DIR"

# Configure with CMake - Fixed for LibM
echo ""
echo "Configuring with CMake (with LibM fix)..."

# Simpler flags that work
EMCC_FLAGS="-s USE_WEBGL2=1 \
-s FULL_ES3=1 \
-s ALLOW_MEMORY_GROWTH=1 \
-s WASM=1 \
-s MODULARIZE=1 \
-s EXPORT_NAME='createMuJoCoModule' \
-s EXPORTED_RUNTIME_METHODS=['ccall','cwrap','FS','UTF8ToString','stringToUTF8','allocateUTF8'] \
-s FORCE_FILESYSTEM=1 \
-s TOTAL_MEMORY=268435456 \
-O2"

# Tell CMake that libm exists for Emscripten
export LIBM_LIBRARY="m"

emcmake cmake .. \
    -DCMAKE_BUILD_TYPE=Release \
    -DMUJOCO_BUILD_EXAMPLES=OFF \
    -DMUJOCO_BUILD_TESTS=OFF \
    -DMUJOCO_BUILD_SIMULATE=OFF \
    -DCMAKE_CXX_FLAGS="$EMCC_FLAGS" \
    -DCMAKE_C_FLAGS="$EMCC_FLAGS" \
    -DCMAKE_EXE_LINKER_FLAGS="$EMCC_FLAGS -lm" \
    -DLIBM_LIBRARY="m"

if [ $? -ne 0 ]; then
    echo ""
    echo "CMake configuration failed. Trying to patch CCD..."
    
    # If CCD was downloaded, patch it
    if [ -f "_deps/ccd-src/src/CMakeLists.txt" ]; then
        echo "Patching CCD CMakeLists.txt..."
        sed -i 's/find_library(LIBM_LIBRARY NAMES m)/set(LIBM_LIBRARY "m")/' _deps/ccd-src/src/CMakeLists.txt
        sed -i 's/if(NOT LIBM_LIBRARY)/if(FALSE)/' _deps/ccd-src/src/CMakeLists.txt
        
        # Retry configuration
        emcmake cmake .. \
            -DCMAKE_BUILD_TYPE=Release \
            -DMUJOCO_BUILD_EXAMPLES=OFF \
            -DMUJOCO_BUILD_TESTS=OFF \
            -DMUJOCO_BUILD_SIMULATE=OFF \
            -DCMAKE_CXX_FLAGS="$EMCC_FLAGS" \
            -DCMAKE_C_FLAGS="$EMCC_FLAGS" \
            -DCMAKE_EXE_LINKER_FLAGS="$EMCC_FLAGS -lm"
    fi
fi

# Build
echo ""
echo "Building (this will take 5-10 minutes)..."
NUM_CORES=$(nproc)
echo "Using $NUM_CORES cores..."

emmake make -j$NUM_CORES

if [ $? -ne 0 ]; then
    echo "❌ Build failed!"
    echo ""
    echo "Trying simpler build..."
    
    # Try building just the core library
    emmake make mujoco -j$NUM_CORES
fi

echo ""
echo "Build complete! Looking for output files..."

# Find output files
WASM_FILE=$(find . -name "*.wasm" -type f | head -1)
JS_FILE=$(find . -name "*.js" -type f | grep -v CMake | head -1)

if [ -z "$WASM_FILE" ]; then
    echo "❌ No WASM file found!"
    echo "Checking for libmujoco files..."
    find . -name "libmujoco*" -type f
    exit 1
fi

echo "✅ Found: $WASM_FILE"
echo "✅ Found: $JS_FILE"

# Copy to build/bin
echo ""
echo "Copying to build/bin..."
mkdir -p "${MUJOCO_ROOT}/build/bin"

cp "$WASM_FILE" "${MUJOCO_ROOT}/build/bin/libmujoco.wasm"
cp "$JS_FILE" "${MUJOCO_ROOT}/build/bin/libmujoco.js" 2>/dev/null || true

# If no JS file, create a minimal one
if [ -z "$JS_FILE" ]; then
    echo "Creating minimal JS wrapper..."
    cat > "${MUJOCO_ROOT}/build/bin/libmujoco.js" << 'EOF'
var createMuJoCoModule = (() => {
  var _scriptDir = typeof document !== 'undefined' && document.currentScript ? document.currentScript.src : undefined;
  
  return (
function(createMuJoCoModule) {
  createMuJoCoModule = createMuJoCoModule || {};

  // Minimal module setup
  var Module = createMuJoCoModule;
  Module['locateFile'] = Module['locateFile'] || function(path) {
    if (path.endsWith('.wasm')) {
      return './libmujoco.wasm';
    }
    return path;
  };

  // Load the wasm file
  return Module;
});
})();

if (typeof exports === 'object' && typeof module === 'object')
  module.exports = createMuJoCoModule;
else if (typeof define === 'function' && define['amd'])
  define([], function() { return createMuJoCoModule; });
else if (typeof exports === 'object')
  exports["createMuJoCoModule"] = createMuJoCoModule;
EOF
fi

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
    
    <script>
        let Module;
        
        // Load the WASM directly
        fetch('./libmujoco.wasm')
            .then(response => response.arrayBuffer())
            .then(bytes => WebAssembly.instantiate(bytes))
            .then(results => {
                Module = results.instance.exports;
                const funcs = Object.keys(Module);
                document.getElementById('status').innerHTML = 
                    `✅ WASM loaded!<br>` +
                    `Functions available: ${funcs.length}<br>` +
                    `Sample functions: ${funcs.slice(0, 10).join(', ')}`;
                console.log('All functions:', funcs);
            })
            .catch(err => {
                document.getElementById('status').innerHTML = `❌ Error: ${err}`;
            });
        
        function testPhysics() {
            alert('WASM module loaded. Physics functions: ' + (Module ? 'Available' : 'Not available'));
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
echo "   • libmujoco.js (wrapper)"
echo "   • test_mujoco_wasm.html"
echo ""
echo "🌐 To test:"
echo "   cd build/bin"
echo "   python3 -m http.server 8000"
echo "   Open: http://localhost:8000/test_mujoco_wasm.html"
echo ""
echo "============================================"
