# Testing Guide for MuJoCo Rendering Improvements

## Summary of Improvements Applied

### 1. **Enhanced Lighting System** (dm_control style)
- Reduced ambient light to 0.3 (was 0.5)
- Increased main directional light to 0.7 (was 0.5)
- Added hemisphere light for better ambient occlusion
- Added fill light with blue tint for realism
- Improved shadow settings with bias adjustment

### 2. **Better Renderer Settings**
- Added `logarithmicDepthBuffer` for better depth precision
- Enabled `sRGBEncoding` for correct color space
- Added `ACESFilmicToneMapping` for cinematic look
- Added `preserveDrawingBuffer` for screenshots

### 3. **Coordinate System Handling**
- Added toggle button "Coord System" to switch between:
  - **MuJoCo->Three.js conversion** (default): Handles Z-up to Y-up conversion
  - **Direct mapping**: No conversion, useful for debugging
- Fixed position conversion: `(x,y,z) → (x,z,-y)`
- Fixed quaternion conversion with proper rotation
- Fixed euler angle conversion

### 4. **Improved Transformations**
- Better handling of `xyaxes` with orthogonality enforcement
- Proper `zaxis` to quaternion conversion
- Support for all MuJoCo orientation formats:
  - `quat` (quaternion)
  - `axisangle` (axis-angle)
  - `euler` (euler angles)
  - `xyaxes` (two orthogonal axes)
  - `zaxis` (single z-axis)

### 5. **Material Improvements**
- Better Phong material settings:
  - Increased color brightness to 0.7
  - Adjusted specular and shininess for realistic metal look
  - Added reflectivity parameter
- Darker background (0x2a2a2a) for better contrast
- Checkerboard-style ground plane

### 6. **Scaling Fixes**
- More conservative STL scaling (only if > 1000 units)
- Better handling of mesh scale attributes
- Support for both uniform and per-axis scaling

## Testing Procedure

### Step 1: Basic Rendering Test
1. Start the server: `python serve_models.py`
2. Open `mujoco_xml_loader_vfs.html` in browser
3. Load a simple model (e.g., "cartpole")
4. Check:
   - ✅ Model appears upright
   - ✅ Lighting looks natural
   - ✅ Shadows are visible
   - ✅ No z-fighting on ground

### Step 2: Coordinate System Test
1. Load a model with known orientation
2. Click "Coord System" button to toggle
3. Compare:
   - With conversion: Model should stand upright (Y-up)
   - Without conversion: Model may appear rotated (Z-up)
4. Choose the mode that renders correctly

### Step 3: Complex Model Test
Test with these models that commonly have issues:
- **franka_emika_panda**: Multi-link arm with complex hierarchy
- **anymal_c**: Quadruped with many joints
- **shadow_hand**: Complex hand with small parts
- **allegro_hand**: Another complex hand model

### Step 4: Transformation Test
For models not rendering correctly:
1. Check console for transformation logs
2. Try toggling coordinate system
3. Look for:
   - Position offsets
   - Rotation issues
   - Scale problems

### Step 5: Performance Test
1. Load a complex model
2. Enable simulation (click "▶ Simulate")
3. Check FPS counter
4. Should maintain 60 FPS for most models

## Common Issues and Solutions

### Issue: Model appears sideways or upside down
**Solution**: Toggle "Coord System" button

### Issue: Model is too small/large
**Solution**: Use scale slider or check mesh scale in XML

### Issue: Parts are disconnected
**Solution**: Check coordinate conversion is enabled

### Issue: Dark or poorly lit model
**Solution**: Verify new lighting system is active

### Issue: Simulation positions don't match visual
**Solution**: Ensure coordinate conversion is consistent between loading and simulation

## Debug Commands

Open browser console (F12) and use:

```javascript
// Check coordinate mode
console.log('Coordinate conversion:', useCoordinateConversion);

// Check body mappings
bodyNameToMesh.forEach((mesh, name) => {
    console.log(`Body ${name}:`, mesh.position, mesh.quaternion);
});

// Force reload with different coordinate system
useCoordinateConversion = !useCoordinateConversion;
loadSelectedModel();

// Check material settings
modelGroup.traverse(child => {
    if (child.material) {
        console.log('Material:', child.material);
    }
});
```

## Expected Results

With these improvements, models should:
1. **Render correctly** in proper orientation
2. **Look more realistic** with improved lighting
3. **Have better depth perception** with shadows
4. **Load faster** with optimized materials
5. **Simulate accurately** with correct coordinate mapping

## Models Known to Work Well

After improvements, these should render correctly:
- ✅ franka_emika_panda
- ✅ ur5e
- ✅ anymal series
- ✅ cassie
- ✅ shadow_hand
- ✅ allegro_hand
- ✅ fetch
- ✅ cartpole
- ✅ humanoid

## Next Steps if Issues Persist

1. **Check XML structure**: Some models may have non-standard XML
2. **Verify asset paths**: Ensure all meshes load correctly
3. **Test individual bodies**: Hide others to isolate issues
4. **Compare with MuJoCo viewer**: Use native viewer as reference
5. **Report specific model**: Note which model and what's wrong

The coordinate system toggle is the most important debugging tool - it allows you to quickly determine if the issue is related to coordinate conversion or something else.
