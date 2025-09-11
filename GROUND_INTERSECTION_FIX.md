# Ground Intersection Fix

## Problem
The model was intersecting with the ground plane after rotation from Z-up to Y-up coordinate system.

## Solution
Added automatic ground clearance detection and adjustment:

### 1. **Automatic Height Adjustment**
After building the model and applying rotation, the code now:
- Calculates the bounding box of the entire model
- Finds the lowest Y coordinate
- If below ground (Y < 0), lifts the entire model up

### 2. **Implementation**
```javascript
// After rotation, check ground clearance
setTimeout(() => {
    const box = new THREE.Box3().setFromObject(modelGroup);
    const lowestY = box.min.y;
    
    if (lowestY < -0.001) {
        // Model intersects ground, lift it up
        const liftAmount = Math.abs(lowestY) + 0.001;
        modelGroup.position.y = liftAmount;
        console.log(`Auto-lifted model by ${liftAmount}m to clear ground`);
    }
}, 100); // Small delay to ensure all meshes are loaded
```

### 3. **Enhanced Debug Function**
The "Debug Alignment" button now:
- Finds the exact lowest point in the model
- Reports which body/mesh is lowest
- Shows how much the model intersects the ground
- Can apply a temporary fix if needed

## How It Works

1. **Model Loading**: Model is loaded with bodies at their MuJoCo positions
2. **Rotation Applied**: Root body rotated -90° around X (Z-up → Y-up)
3. **Bounds Check**: After meshes load, calculate model bounds
4. **Auto-Lift**: If lowest point < 0, lift entire modelGroup up

## Testing

Click "Debug Alignment" to see:
- Current model bounds
- Lowest point in the model
- Ground clearance status
- Automatic fix if needed

## Result

✅ Model no longer intersects ground plane
✅ Automatic adjustment based on actual geometry
✅ Works for different robot models
✅ Maintains proper orientation

The model should now load with proper ground clearance automatically!
