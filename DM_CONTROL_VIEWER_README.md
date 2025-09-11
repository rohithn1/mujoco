# MuJoCo DM Control Style Web Viewer

## Overview

This implementation brings the sophisticated rendering pipeline from Google DeepMind's `dm_control` viewer to the web using Three.js. It replicates the key features of the Python + OpenGL renderer in a browser-based environment.

## System Architecture

### 1. Rendering Pipeline Comparison

#### Original dm_control (Python + OpenGL):
```
Physics (MuJoCo) → mjvScene → OpenGL Context → Render Buffer → Display
                      ↓
                 mjvOption (visualization settings)
                      ↓
                 mjvPerturb (interaction)
```

#### Web Implementation (Three.js):
```
Physics (MuJoCo WASM) → WebAssembly Memory → Three.js Scene → WebGL → Canvas
                              ↓
                     Body Position/Rotation Updates
                              ↓
                     Visualization Components
```

### 2. Key Components Replicated

#### A. **Scene Camera System** (`renderer.SceneCamera`)
- **Free Camera**: Orbital controls with damping
- **Fixed Cameras**: Predefined viewpoints from XML
- **Tracking Camera**: Follows selected body
- **Implementation**: Three.js OrbitControls with custom tracking logic

#### B. **Render Settings** (`renderer.RenderSettings`)
- **Visualization Flags**: Wireframe, joints, COM, contacts, inertia
- **Render Modes**: Normal, wireframe, transparent
- **Label Modes**: None, body, joint, geom
- **Geom/Site Groups**: Toggle visibility by group (0-9 keys)

#### C. **Perturbation System** (`renderer.Perturbation`)
- **Object Selection**: Double-click to select bodies
- **Object Manipulation**: Ctrl+drag to move/rotate
- **Force Application**: Applied through MuJoCo's perturbation API

#### D. **Viewport Components** (`views.ViewportLayout`)
- **Status Panel**: FPS, simulation time, CPU usage
- **Help Panel**: Keyboard shortcuts reference
- **Camera Info Panel**: Position, target, distance
- **Render Settings Panel**: Toggle visualization options

#### E. **Post-Processing Pipeline**
- **FXAA**: Anti-aliasing for smoother edges
- **Tone Mapping**: ACES Filmic for better color grading
- **Shadow Mapping**: PCF soft shadows
- **Depth Buffer Visualization**: Real-time depth display

### 3. MuJoCo Integration

#### Memory Access Pattern:
```javascript
// Reading body positions from WebAssembly heap
const x = mujocoModule.HEAPF64[xposPtr + bodyIndex * 3];
const y = mujocoModule.HEAPF64[xposPtr + bodyIndex * 3 + 1];
const z = mujocoModule.HEAPF64[xposPtr + bodyIndex * 3 + 2];

// Reading quaternions
const qw = mujocoModule.HEAPF64[xquatPtr + bodyIndex * 4];
const qx = mujocoModule.HEAPF64[xquatPtr + bodyIndex * 4 + 1];
const qy = mujocoModule.HEAPF64[xquatPtr + bodyIndex * 4 + 2];
const qz = mujocoModule.HEAPF64[xquatPtr + bodyIndex * 4 + 3];
```

#### Virtual File System:
```javascript
// Mirror assets into Emscripten FS
mujocoModule.FS.writeFile('/working/model.xml', xmlData);
mujocoModule.FS.writeFile('/working/assets/mesh.stl', meshData);

// Load model from virtual FS
mjModel = mujocoModule._mj_loadXML(filenamePtr, 0, errorPtr, errorBufSize);
```

### 4. Visualization Features

#### Lighting Setup (dm_control style):
- Ambient light: 0.3 intensity
- Main directional light: 0.7 intensity (sun)
- Fill light: 0.3 intensity
- Hemisphere light for ambient occlusion

#### Material System:
- Phong shading for realistic appearance
- Transparent mode for see-through visualization
- Wireframe overlay for structure analysis

#### Ground Plane:
- Checkerboard pattern (dm_control signature look)
- Grid overlay for scale reference
- Shadow receiving for depth perception

### 5. Input Handling

#### Keyboard Shortcuts (dm_control compatible):
| Key | Action |
|-----|--------|
| F1 | Toggle help panel |
| F2 | Toggle status panel |
| F6 | Cycle render mode |
| F7 | Cycle label mode |
| F11 | Print camera info |
| Space | Play/Pause simulation |
| Backspace | Reset simulation |
| → | Step simulation |
| = | Speed up time |
| - | Slow down time |
| [ ] | Switch cameras |
| 0-9 | Toggle geom groups |
| Shift+0-9 | Toggle site groups |
| Ctrl+A | Zoom to scene |
| Esc | Free look mode |

#### Mouse Controls:
- **Left drag**: Rotate camera
- **Right drag**: Pan camera
- **Scroll**: Zoom in/out
- **Left double-click**: Select body
- **Right double-click**: Center on body
- **Ctrl+Right double-click**: Track body
- **Ctrl+drag**: Perturb selected body

### 6. Performance Optimizations

1. **Mesh Caching**: Reuse loaded geometries
2. **Instanced Rendering**: For repeated elements
3. **LOD System**: Level of detail for complex models
4. **Frustum Culling**: Don't render off-screen objects
5. **Dirty Flag System**: Only update changed elements

## Usage

### Basic Setup:

```html
<!DOCTYPE html>
<html>
<head>
    <script src="three.min.js"></script>
    <script src="OrbitControls.js"></script>
    <script src="mujoco.js"></script>
</head>
<body>
    <div id="canvas-container"></div>
    <script>
        const viewer = new DMControlViewer();
        viewer.loadModel('robot.xml');
    </script>
</body>
</html>
```

### Advanced Configuration:

```javascript
const viewer = new DMControlViewer({
    // Camera settings
    cameraSettings: {
        fov: 45,
        near: 0.01,
        far: 1000,
        position: [3, 2, 5]
    },
    
    // Render settings
    renderSettings: {
        shadows: true,
        antialias: true,
        toneMapping: 'ACES',
        fog: true
    },
    
    // Visualization flags
    visualizationFlags: {
        wireframe: false,
        joints: true,
        com: false,
        contacts: true
    },
    
    // Simulation settings
    simulationSettings: {
        timestep: 0.002,
        gravity: [0, 0, -9.81]
    }
});
```

## Key Differences from Original dm_control

1. **Rendering Backend**: WebGL instead of desktop OpenGL
2. **Physics Access**: WebAssembly heap instead of direct memory
3. **File System**: Virtual FS instead of native file access
4. **UI Framework**: HTML/CSS overlays instead of GLFW/ImGui
5. **Performance**: Browser limitations vs native execution

## Integration with Existing MuJoCo Loader

The dm_control style viewer can be integrated with your existing `mujoco_xml_loader_vfs.html`:

```javascript
// Add dm_control rendering features to existing viewer
class EnhancedMuJoCoViewer extends DMControlViewer {
    constructor() {
        super();
        // Inherit existing loader functionality
        this.initExistingLoader();
    }
    
    initExistingLoader() {
        // Integrate parseModelXML, buildModel, etc.
        // from mujoco_xml_loader_vfs.html
    }
}
```

## Performance Considerations

1. **Frame Budget**: Keep physics simulation under 16ms for 60 FPS
2. **Memory Management**: Clean up Three.js objects to prevent leaks
3. **WebAssembly Heap**: Monitor heap usage for large models
4. **Render Calls**: Batch similar objects to reduce draw calls

## Future Enhancements

1. **mjvFigure**: Implement 2D plotting for sensor data
2. **Record/Playback**: Save and replay simulations
3. **Multi-viewport**: Split screen with different camera angles
4. **VR Support**: WebXR integration for immersive viewing
5. **Physics Debugging**: Contact forces, constraint visualization

## Conclusion

This implementation successfully replicates the core rendering pipeline of dm_control's viewer in a web environment, providing:

- Professional-grade visualization quality
- Comprehensive interaction capabilities
- Real-time physics simulation display
- Extensible component architecture

The system maintains compatibility with MuJoCo's data structures while leveraging Three.js's powerful rendering capabilities, creating a bridge between the robustness of dm_control and the accessibility of web technologies.
