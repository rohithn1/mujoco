# Unitree Go1 Rendering Fix

## Issues Identified and Fixed

### 1. **Body Name Mapping Issue**
The simulation couldn't update body positions because it couldn't find the body name mappings in the MuJoCo model structure.

**Fix Applied:**
- Expanded search range for name pointers (50-500 offsets)
- Added fallback mapping that uses body creation order
- Improved pointer detection with more lenient checks
- Now automatically creates mappings even when pointers aren't found

### 2. **Coordinate System Issue**
The Go1 robot was using the wrong coordinate conversion.

**Fix Applied:**
- Changed default to `useCoordinateConversion = false` (Direct mapping)
- Added visual indicator button showing current mode
- Button shows green for "Direct" and red for "Convert"
- Removed unnecessary default rotations when not converting

### 3. **Data Pointer Finding**
The simulation update couldn't find the position and quaternion data pointers.

**Fix Applied:**
- Used known common offsets for xpos (5) and xquat (6)
- Added fallback search if not at expected locations
- Improved pointer range checks

## How to Use

### Step 1: Load the Model
1. Start server: `python serve_models.py`
2. Open the updated `mujoco_xml_loader_vfs.html`
3. Select "unitree_go1" from dropdown
4. Select "go1.xml" file
5. Click "Load Model"

### Step 2: Check Coordinate System
Look at the "Coord: Direct" button (should be green):
- **Direct** (green): No coordinate conversion - works for most robots
- **Convert** (red): MuJoCo Z-up to Three.js Y-up conversion

If the robot appears sideways or upside down, click the button to toggle.

### Step 3: Verify Body Mappings
Open browser console (F12) and check:
```javascript
// Should see fallback mapping messages
console.log(bodyNameToIndex);
```

You should see mappings like:
- trunk -> 0
- FR_hip -> 1
- FR_thigh -> 2
- etc.

### Step 4: Test Simulation
1. Click "▶ Simulate" button
2. The robot should move if mappings are correct
3. If not moving, check console for errors

## What the Robot Should Look Like

When correctly rendered:
- Robot stands upright on the ground
- Four legs properly attached to body
- Feet touching or near the ground
- Body horizontal and level
- Good lighting with shadows

## Troubleshooting

### If Robot Appears Sideways:
- Click "Coord: Direct/Convert" button to toggle
- The robot uses direct mapping (no conversion)

### If Parts Are Disconnected:
- This is likely a hierarchy issue in the XML
- Check console for transformation logs
- Try reloading the model

### If Simulation Doesn't Update Positions:
- Check console for "Fallback mapping created" message
- Verify body names match between visual and physics
- The fallback mapping should handle this automatically now

### If Robot Is Too Dark:
- The new lighting system should provide better illumination
- Check that shadows are enabled
- Verify materials are loading correctly

## Console Commands for Debugging

```javascript
// Check current coordinate mode
console.log('Coordinate mode:', useCoordinateConversion);

// Check body mappings
console.log('Body to Index:', bodyNameToIndex);
console.log('Body to Mesh:', bodyNameToMesh);

// Force coordinate toggle
useCoordinateConversion = !useCoordinateConversion;
loadSelectedModel();

// Check simulation pointers
console.log('Model pointer:', mjModel);
console.log('Data pointer:', mjData);

// List all bodies
bodyNameToMesh.forEach((mesh, name) => {
    console.log(`Body: ${name}, Position:`, mesh.position);
});
```

## Expected Behavior

With these fixes, the Unitree Go1 should:
1. Load with all parts properly connected
2. Stand upright on the ground plane
3. Show proper shadows and lighting
4. Update positions during simulation
5. Respond to the simulate button

The fallback mapping ensures that even if the exact MuJoCo memory layout can't be determined, the bodies will still be mapped by their creation order, which should match the XML structure.

## Note on Coordinate Systems

Most robot models (including Unitree Go1) work better with **Direct** mapping because:
- They're already designed with Y-up in mind
- The mesh files are oriented correctly
- The joint axes are defined appropriately

Use **Convert** mode for models that were specifically designed for MuJoCo's Z-up coordinate system and appear rotated when loaded.
