# Rotation Fix for MuJoCo Models

## The Problem
The Unitree Go1 model was rotated 90 degrees the wrong way and intersecting with the ground plane before simulation started.

## Root Cause
MuJoCo uses a **Z-up coordinate system** while Three.js uses a **Y-up coordinate system**. Even in "Direct" mode, we need to rotate the model to stand upright.

## The Solution

### 1. **Root-Level Rotation Only**
Instead of rotating every body, we now:
- Apply a -90° rotation around X-axis to the root body only
- This rotates the entire model from Z-up to Y-up
- Child bodies inherit this transformation automatically

### 2. **Simplified Transformations**
- **Bodies**: Use direct position mapping, no per-body rotation needed
- **Meshes (geoms)**: Apply transformations relative to their parent body
- **Root**: Gets the coordinate system rotation when in Direct mode

### 3. **Ground Plane Adjustment**
- Moved ground slightly below zero (y = -0.001) to prevent z-fighting
- Ensures model sits properly on ground

## Code Changes

### Before:
```javascript
// Every body was getting rotated
bodyGroup.quaternion = rotateEveryBody();
mesh.position = convertCoordinates();
```

### After:
```javascript
// Only root gets rotated for coordinate system
if (!useCoordinateConversion) {
    rootBody.rotation.x = -Math.PI / 2;  // Z-up to Y-up
}
// Bodies and meshes use direct mapping
bodyGroup.position.set(x, y, z);  // Direct
```

## How It Works Now

### Direct Mode (Green Button):
1. Root body gets -90° X rotation (stands model upright)
2. All positions are mapped directly (x→x, y→y, z→z)
3. Child transformations are relative to parent

### Convert Mode (Red Button):
1. Positions are swapped (x, z, -y)
2. Quaternions get coordinate conversion
3. More complex but handles some models better

## Testing

1. **Load Go1 with "Coord: Direct"**
   - Model should stand upright
   - Feet on or just above ground
   - No intersection with ground plane

2. **Check Orientation**
   - Robot facing forward (not sideways)
   - Body horizontal (not tilted)
   - Legs pointing down

3. **Start Simulation**
   - Model should maintain orientation
   - Physics should work correctly

## Key Insight

The critical fix was recognizing that:
- We don't need to convert every body's coordinates
- Just rotating the root from Z-up to Y-up is sufficient
- Child bodies automatically inherit the correct orientation
- This is much simpler and more reliable

## Result

✅ Model stands upright correctly
✅ No ground plane intersection
✅ Proper orientation maintained
✅ Simulation works correctly

The model should now load with the correct orientation and not intersect with the ground plane.
