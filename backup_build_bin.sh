#!/bin/bash

# Backup script for build/bin directory
# Run this ONCE before building

echo "============================================"
echo "  Backing up build/bin files"
echo "============================================"
echo ""

MUJOCO_ROOT="$(pwd)"
BACKUP_DIR="${MUJOCO_ROOT}/backup_build_bin_$(date +%Y%m%d_%H%M%S)"
CURRENT_BUILD_BIN="${MUJOCO_ROOT}/build/bin"

if [ ! -d "$CURRENT_BUILD_BIN" ]; then
    echo "❌ No build/bin directory found to backup"
    exit 1
fi

echo "Creating backup at: $BACKUP_DIR"
mkdir -p "$BACKUP_DIR"

# Copy all files
cp -r "$CURRENT_BUILD_BIN"/* "$BACKUP_DIR/" 2>/dev/null || true

# Count files
FILE_COUNT=$(find "$BACKUP_DIR" -type f | wc -l)

echo ""
echo "✅ Backed up $FILE_COUNT files"
echo ""
echo "📁 Backup location:"
echo "   WSL: $BACKUP_DIR"
if command -v wslpath &> /dev/null; then
    echo "   Windows: $(wslpath -w "$BACKUP_DIR")"
fi
echo ""
echo "Important files backed up:"
ls -lh "$BACKUP_DIR"/*.html 2>/dev/null | head -5 || true
ls -lh "$BACKUP_DIR"/*.py 2>/dev/null | head -5 || true
echo ""
echo "✅ Backup complete! Now you can run ./build_mujoco_wasm.sh"
