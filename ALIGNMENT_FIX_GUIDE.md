# Model Alignment Fix Guide

## Problem
The Unitree Go1 model looks correct while loading meshes, but becomes misaligned after loading completes.

## Fixes Applied

### 1. **Removed Automatic Camera Fitting**
- The camera no longer automatically repositions the model
- Added manual "Fit to Scene" button for optional camera adjustment
- Prevents model from being repositioned after loading

### 2. **Fixed Model Positioning**
- Model position is no longer automatically adjusted to sit on ground
- Only adjusts if model is significantly below ground (< -0.1)
- Prevents unnecessary vertical shifts

### 3. **Improved Mesh Loading**
- All meshes are loaded and configured before being added to scene
- Prevents sequential transformations from accumulating errors
- Ensures consistent alignment across all parts

### 4. **Added Debug Tools**
- "Debug Alignment" button to inspect all body positions
- Shows local and world positions for each body
- Helps identify where misalignment occurs

## How to Test

### Step 1: Load the Model
1. Refresh the page
2. Select "unitree_go1" and "go1.xml"
3. Click "Load Model"
4. **DON'T** click any camera buttons yet

### Step 2: Check Initial State
After loading completes:
1. The model should maintain its alignment
2. Camera stays at default position
3. Check console for "Model loading complete" message

### Step 3: Debug if Misaligned
If the model is misaligned:
1. Click "Debug Alignment" button
2. Check console output for body positions
3. Look for unexpected values or transformations

### Step 4: Try Different Settings
1. **Coordinate System**: Click "Coord: Direct/Convert" to toggle
   - Direct (green): No coordinate conversion
   - Convert (red): MuJoCo Z-up to Three.js Y-up

2. **Camera Controls**: Use these manually
   - "Reset Camera": Returns to default view
   - "Fit to Scene": Adjusts camera to fit model (doesn't move model)

## Console Commands

```javascript
// Check model state
debugModelAlignment();

// Check specific body
const trunk = bodyNameToMesh.get('trunk');
console.log('Trunk position:', trunk.position);
console.log('Trunk children:', trunk.children.length);

// Check model group
console.log('Model group:', modelGroup);
console.log('Model position:', modelGroup.position);

// Force update matrices
modelGroup.updateMatrixWorld(true);

// List all transformations
modelGroup.traverse(obj => {
    if (obj.name) {
        console.log(obj.name, obj.position.toArray());
    }
});
```

## Expected Behavior

### During Loading:
- Bodies appear at correct positions
- Progress bar shows "Loading meshes..."
- Console shows "Building body: [name]" messages

### After Loading:
- Model maintains alignment from loading phase
- No sudden jumps or repositioning
- All parts stay connected
- Progress shows "Complete!"

## Common Issues and Solutions

### Issue: Model jumps after loading
**Cause**: Automatic camera fitting was repositioning model
**Solution**: Already fixed - camera fitting is now manual

### Issue: Parts disconnected
**Cause**: Parent-child transformations accumulating
**Solution**: Check coordinate system toggle

### Issue: Model sideways
**Cause**: Wrong coordinate system
**Solution**: Toggle "Coord: Direct/Convert" button

### Issue: Model too high/low
**Cause**: Automatic ground positioning
**Solution**: Already fixed - only adjusts if significantly below ground

## What Should Work Now

With these fixes:
1. ✅ Model stays aligned after loading
2. ✅ No automatic repositioning
3. ✅ Manual camera controls available
4. ✅ Debug tools to inspect alignment
5. ✅ Coordinate system toggle visible

## If Still Misaligned

Try this sequence:
1. Clear browser cache (Ctrl+Shift+R)
2. Load page fresh
3. Toggle coordinate system before loading
4. Load model
5. Use "Debug Alignment" to check positions
6. Manually adjust camera with mouse controls

The key change is that the model is no longer automatically repositioned after loading, which should preserve the correct alignment you see during the loading phase.
