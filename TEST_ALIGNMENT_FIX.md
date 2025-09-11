# Test the Alignment Fix

## What Was Fixed

The main issue was that the model was being transformed AFTER loading completed, specifically:

1. **Simulation initialization was updating positions immediately** - Now it waits until you press play
2. **updateVisualizationFromSimulation() was called during init** - Now only updates when simulation is running
3. **Model positions were being overwritten** - Now preserves initial positions until simulation starts

## How to Test

### Step 1: Clear Everything
1. Hard refresh the page (Ctrl+Shift+R)
2. Open browser console (F12)

### Step 2: Load the Model
1. Make sure it shows "Coord: Direct" (green button)
2. Select "unitree_go1" → "go1.xml"
3. Click "Load Model"
4. **Watch the model during loading** - it should look correct

### Step 3: After Loading Completes
The model should:
- ✅ Stay in the same position as during loading
- ✅ NOT jump or reposition
- ✅ Maintain proper alignment
- ✅ Show "Model loading complete" in console

### Step 4: Check Debug Info
Click "Debug Alignment" button and verify:
- All bodies are at expected positions
- No unexpected transformations
- Model group position is [0, 0, 0]

### Step 5: Test Simulation
1. Click "▶ Simulate" button
2. ONLY NOW should the positions start updating
3. The robot should animate properly

## Console Commands to Verify

```javascript
// Check model state
console.log('Model load complete:', modelLoadComplete);
console.log('Is paused:', isPaused);
console.log('Is simulating:', isSimulating);

// Check initial positions are stored
console.log('Initial positions:', bodyInitialPositions);

// Check current positions
bodyNameToMesh.forEach((mesh, name) => {
    const initial = bodyInitialPositions.get(name);
    console.log(`${name}: Current:`, mesh.position.toArray(), 
                'Initial:', initial ? initial.position.toArray() : 'not stored');
});

// Verify model group hasn't moved
console.log('Model group position:', modelGroup.position.toArray());
console.log('Model group rotation:', modelGroup.rotation.toArray());
```

## What Changed

### Before:
1. Model loads correctly
2. initializeSimulation() runs immediately
3. updateVisualizationFromSimulation() overwrites positions
4. Model becomes misaligned

### After:
1. Model loads correctly
2. initializeSimulation() is delayed
3. Positions are NOT updated until simulation starts
4. Model stays aligned
5. Press play to start simulation and position updates

## Key Improvements

1. **modelLoadComplete flag** - Prevents simulation from interfering during load
2. **Delayed initialization** - MuJoCo init happens 200ms after model loads
3. **No automatic updates** - Positions only update when simulation is running
4. **Initial position storage** - Can restore original positions on reset

## If It Still Misaligns

Try these in order:
1. Check console for any errors
2. Toggle coordinate system and reload
3. Use "Debug Alignment" to see where misalignment occurs
4. Check if it only happens with specific models

The key change is that **the model positions are now preserved exactly as loaded** until you explicitly start the simulation. This should fix the alignment issue you were seeing.
