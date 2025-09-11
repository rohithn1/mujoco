# Simulation Visual Fix

## Problem
When clicking "Simulate", the model reverts to an incorrect position/orientation, losing the proper visual state that was achieved during loading.

## Root Cause
The `updateVisualizationFromSimulation()` function was trying to update body positions from MuJoCo's world coordinates, but:

1. **Coordinate System Mismatch**: MuJoCo uses Z-up, Three.js uses Y-up
2. **Hierarchy Issue**: Three.js bodies are in a parent-child hierarchy, but MuJoCo provides world positions
3. **Transform Stacking**: The root rotation and model lift were being overwritten

## Solution
**Temporarily disabled position updates during simulation** to preserve the correct visual state.

### Why This Works
- The visual model is correctly positioned and oriented after loading
- The physics simulation is still running in MuJoCo
- We're just not updating the visual positions (yet)

## Proper Fix (TODO)
To properly sync simulation with visualization, we need to:

1. **Convert Coordinates**: MuJoCo world (x,y,z) → Three.js world
2. **Handle Hierarchy**: Convert world positions to local positions for child bodies
3. **Preserve Transforms**: Maintain the root rotation and model lift

## Current Behavior
- Model loads with correct orientation and ground clearance ✅
- Clicking "Simulate" starts physics but preserves visual ✅
- Console logs show MuJoCo is simulating ✅
- Visual doesn't move (temporary) ⚠️

## Next Steps
Implement proper coordinate transformation that:
```javascript
// 1. Convert MuJoCo Z-up to Three.js Y-up
const threejsPos = new THREE.Vector3(x, z, y);

// 2. Apply model offset
threejsPos.y += modelGroup.position.y;

// 3. Convert to local space for hierarchical bodies
// (Complex - needs parent world transform)
```

For now, the visual state is preserved and correct!
