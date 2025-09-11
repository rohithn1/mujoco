#!/usr/bin/env python3
"""
MuJoCo Combined Server for Windows/Linux/Mac
Single file server that handles everything
Run with: python mujoco_server.py
"""

import asyncio
import base64
import json
import io
import os
import sys
import time
from pathlib import Path
from typing import Optional
import mimetypes
import argparse

# Check and install dependencies if needed
def check_dependencies():
    """Check and install required dependencies"""
    required = {
        'mujoco': 'mujoco',
        'aiohttp': 'aiohttp',
        'aiohttp_cors': 'aiohttp-cors',
        'PIL': 'pillow',
        'numpy': 'numpy'
    }
    
    missing = []
    for module, package in required.items():
        try:
            __import__(module)
        except ImportError:
            missing.append(package)
    
    if missing:
        print(f"Missing dependencies: {', '.join(missing)}")
        print("Installing...")
        import subprocess
        subprocess.check_call([sys.executable, '-m', 'pip', 'install'] + missing)
        print("Dependencies installed successfully!")
        print("Please restart the server.")
        sys.exit(0)

# Check dependencies before importing
check_dependencies()

# Now import everything
import numpy as np
from aiohttp import web
import aiohttp_cors

try:
    import mujoco
except ImportError:
    print("ERROR: MuJoCo not installed properly")
    sys.exit(1)

try:
    from PIL import Image
except ImportError:
    print("ERROR: PIL not installed properly")
    sys.exit(1)


class MuJoCoRenderer:
    """Handles MuJoCo model loading and rendering"""
    
    def __init__(self, width=640, height=480):
        self.model = None
        self.data = None
        self.renderer = None
        self.scene = None
        self.camera = None
        self.width = width
        self.height = height
        self.frame_count = 0
        self.last_frame_time = time.time()
        self.fps = 0
        
    def load_model(self, xml_path: str) -> bool:
        """Load a MuJoCo model from XML file"""
        try:
            # Clean up previous model
            if self.renderer:
                self.renderer = None
            if self.data:
                self.data = None
            if self.model:
                self.model = None
            
            # Load the model
            self.model = mujoco.MjModel.from_xml_path(xml_path)
            self.data = mujoco.MjData(self.model)
            
            # Create renderer
            self.renderer = mujoco.Renderer(self.model, height=self.height, width=self.width)
            
            # Setup scene
            self.scene = mujoco.MjvScene(self.model, maxgeom=10000)
            
            # Setup camera
            self.camera = mujoco.MjvCamera()
            self.camera.type = mujoco.mjtCamera.mjCAMERA_FREE
            self.camera.distance = 2.0
            self.camera.azimuth = 135
            self.camera.elevation = -20
            self.camera.lookat = np.array([0.0, 0.0, 0.5])
            
            print(f"✓ Model loaded: {Path(xml_path).name}")
            print(f"  Bodies: {self.model.nbody}, Joints: {self.model.njnt}")
            
            return True
        except Exception as e:
            print(f"✗ Error loading model: {e}")
            return False
    
    def step(self):
        """Step the simulation forward"""
        if self.model and self.data:
            mujoco.mj_step(self.model, self.data)
    
    def render(self) -> Optional[bytes]:
        """Render current frame and return as JPEG bytes"""
        if not self.model or not self.data or not self.renderer:
            return None
        
        try:
            # Update scene
            mujoco.mjv_updateScene(
                self.model, self.data, mujoco.MjvOption(), None,
                self.camera, mujoco.mjtCatBit.mjCAT_ALL, self.scene
            )
            
            # Render to pixels
            self.renderer.update_scene(self.data, self.camera)
            pixels = self.renderer.render()
            
            # Convert to PIL Image
            image = Image.fromarray(pixels)
            
            # Update FPS counter
            self.frame_count += 1
            current_time = time.time()
            if current_time - self.last_frame_time > 1.0:
                self.fps = self.frame_count / (current_time - self.last_frame_time)
                self.frame_count = 0
                self.last_frame_time = current_time
            
            # Convert to JPEG
            buffer = io.BytesIO()
            image.save(buffer, format='JPEG', quality=85)
            return buffer.getvalue()
            
        except Exception as e:
            print(f"Render error: {e}")
            return None
    
    def reset(self):
        """Reset simulation to initial state"""
        if self.model and self.data:
            mujoco.mj_resetData(self.model, self.data)


class MuJoCoServer:
    """Combined HTTP model server and WebSocket renderer"""
    
    def __init__(self, models_dir: str = None):
        # Find models directory
        if models_dir:
            self.models_dir = Path(models_dir)
        else:
            # Default to mujoco_menagerie location
            default_paths = [
                Path('/home/rohith/c/squarecube/mujoco_menagerie'),
                Path('C:/Users/Rohith/squarecube/mujoco_menagerie'),
                Path.home() / 'squarecube' / 'mujoco_menagerie',
            ]
            
            # Find the first existing path
            for path in default_paths:
                if path.exists():
                    self.models_dir = path
                    print(f"✅ Found MuJoCo Menagerie at: {self.models_dir}")
                    break
            else:
                # Fallback to local models directory
                script_dir = Path(__file__).parent
                self.models_dir = script_dir / 'models'
                print(f"⚠️ Using fallback models directory: {self.models_dir}")
        
        self.renderer = MuJoCoRenderer()
        self.app = web.Application()
        self.websockets = set()
        self.is_simulating = False
        self.setup_routes()
        self.setup_cors()
        
    def setup_routes(self):
        """Setup all HTTP and WebSocket routes"""
        # Main pages
        self.app.router.add_get('/', self.index_handler)
        self.app.router.add_get('/mujoco_xml_loader_vfs.html', self.serve_viewer)
        
        # Model API (both old and new endpoints for compatibility)
        self.app.router.add_get('/models', self.list_models)
        self.app.router.add_get('/api/models', self.list_models)  # Legacy endpoint
        self.app.router.add_get('/api/xml-files', self.list_xml_files)  # Legacy endpoint
        self.app.router.add_get('/models/{model_name}', self.list_model_files)
        self.app.router.add_get('/models/{model_name}/{file_path:.*}', self.serve_model_file)
        
        # WebSocket and control
        self.app.router.add_get('/ws', self.websocket_handler)
        self.app.router.add_post('/load_model', self.load_model_handler)
        self.app.router.add_post('/control', self.control_handler)
        self.app.router.add_get('/status', self.status_handler)
        
    def setup_cors(self):
        """Setup CORS for all routes"""
        cors = aiohttp_cors.setup(self.app, defaults={
            "*": aiohttp_cors.ResourceOptions(
                allow_credentials=True,
                expose_headers="*",
                allow_headers="*",
                allow_methods="*"
            )
        })
        
        for route in list(self.app.router.routes()):
            if route.resource:
                cors.add(route)
    
    async def index_handler(self, request):
        """Serve the main index page"""
        html = """<!DOCTYPE html>
<html>
<head>
    <title>MuJoCo Server</title>
    <style>
        body {
            font-family: 'Segoe UI', Arial, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 40px;
            margin: 0;
        }
        .container {
            max-width: 800px;
            margin: 0 auto;
            background: rgba(255,255,255,0.1);
            padding: 30px;
            border-radius: 15px;
            backdrop-filter: blur(10px);
        }
        h1 { font-size: 2.5em; margin-bottom: 10px; }
        .status { 
            background: rgba(0,0,0,0.3);
            padding: 15px;
            border-radius: 8px;
            margin: 20px 0;
        }
        .button {
            display: inline-block;
            padding: 12px 24px;
            background: white;
            color: #667eea;
            text-decoration: none;
            border-radius: 25px;
            font-weight: bold;
            margin: 10px 5px;
            transition: transform 0.2s;
        }
        .button:hover {
            transform: scale(1.05);
        }
        code {
            background: rgba(0,0,0,0.3);
            padding: 2px 6px;
            border-radius: 4px;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>🤖 MuJoCo Server Running</h1>
        <p>Single Python server for MuJoCo models and rendering</p>
        
        <div class="status">
            <h3>Quick Start:</h3>
            <a href="/mujoco_xml_loader_vfs.html" class="button">Open Model Viewer</a>
        </div>
        
        <div class="status">
            <h3>Server Endpoints:</h3>
            <ul>
                <li><code>/models</code> - List available models</li>
                <li><code>/ws</code> - WebSocket for video streaming</li>
                <li><code>/status</code> - Server status</li>
            </ul>
        </div>
        
        <div class="status">
            <h3>How to Use:</h3>
            <ol>
                <li>Click "Open Model Viewer" above</li>
                <li>Select a model from the dropdown</li>
                <li>Click "Load Model"</li>
                <li>Click "Simulate" to see physics in action</li>
            </ol>
        </div>
    </div>
</body>
</html>"""
        return web.Response(text=html, content_type='text/html')
    
    async def serve_viewer(self, request):
        """Serve the main viewer HTML"""
        viewer_path = Path(__file__).parent / 'mujoco_xml_loader_vfs.html'
        if not viewer_path.exists():
            return web.Response(text='Viewer file not found', status=404)
        
        with open(viewer_path, 'r', encoding='utf-8') as f:
            content = f.read()
        return web.Response(text=content, content_type='text/html')
    
    async def list_models(self, request):
        """List available models"""
        models = []
        if self.models_dir.exists():
            for item in self.models_dir.iterdir():
                if item.is_dir() and not item.name.startswith('.'):
                    # Check if it has any XML files
                    xml_files = list(item.glob('*.xml')) + list(item.glob('**/*.xml'))
                    if xml_files:
                        models.append(item.name)
        
        print(f"📋 Found {len(models)} models in {self.models_dir}")
        if models:
            print(f"   Models: {', '.join(models[:5])}{'...' if len(models) > 5 else ''}")
        
        # Return in the format expected by the frontend
        return web.json_response(sorted(models))
    
    async def list_xml_files(self, request):
        """List XML files for a specific model (legacy endpoint)"""
        model_name = request.query.get('model', '')
        if not model_name:
            return web.json_response([])
        
        model_path = self.models_dir / model_name
        if not model_path.exists():
            return web.json_response([])
        
        xml_files = []
        for file_path in model_path.rglob('*.xml'):
            if file_path.is_file():
                relative = file_path.relative_to(model_path)
                name = str(relative).replace('\\', '/')
                xml_files.append({
                    'name': name,
                    'displayName': name
                })
        
        return web.json_response(sorted(xml_files, key=lambda x: x['name']))
    
    async def list_model_files(self, request):
        """List files in a model directory"""
        model_name = request.match_info['model_name']
        model_path = self.models_dir / model_name
        
        if not model_path.exists():
            return web.json_response({'error': 'Model not found'}, status=404)
        
        files = []
        for file_path in model_path.rglob('*'):
            if file_path.is_file() and not file_path.name.startswith('.'):
                relative = file_path.relative_to(model_path)
                files.append(str(relative).replace('\\', '/'))  # Windows fix
        
        xml_files = [f for f in files if f.endswith('.xml')]
        assets = [f for f in files if not f.endswith('.xml')]
        
        return web.json_response({
            'model': model_name,
            'xml_files': sorted(xml_files),
            'assets': sorted(assets)
        })
    
    async def serve_model_file(self, request):
        """Serve a model file"""
        model_name = request.match_info['model_name']
        file_path = request.match_info['file_path']
        
        full_path = self.models_dir / model_name / file_path
        
        if not full_path.exists() or not full_path.is_file():
            return web.Response(text='File not found', status=404)
        
        # Determine content type
        content_type, _ = mimetypes.guess_type(str(full_path))
        if not content_type:
            ext = full_path.suffix.lower()
            content_types = {
                '.xml': 'application/xml',
                '.stl': 'model/stl',
                '.obj': 'model/obj',
                '.mtl': 'model/mtl'
            }
            content_type = content_types.get(ext, 'application/octet-stream')
        
        # Read and serve file
        try:
            if 'text' in content_type or 'xml' in content_type:
                with open(full_path, 'r', encoding='utf-8') as f:
                    content = f.read()
                return web.Response(text=content, content_type=content_type)
            else:
                with open(full_path, 'rb') as f:
                    content = f.read()
                return web.Response(body=content, content_type=content_type)
        except Exception as e:
            return web.Response(text=f'Error: {e}', status=500)
    
    async def websocket_handler(self, request):
        """Handle WebSocket connections"""
        ws = web.WebSocketResponse()
        await ws.prepare(request)
        self.websockets.add(ws)
        print(f"✓ WebSocket client connected (total: {len(self.websockets)})")
        
        try:
            async for msg in ws:
                if msg.type == web.WSMsgType.TEXT:
                    data = json.loads(msg.data)
                    
                    if data.get('command') == 'start_stream':
                        self.is_simulating = True
                        asyncio.create_task(self.stream_loop(ws))
                    
                    elif data.get('command') == 'stop_stream':
                        self.is_simulating = False
                        
        except Exception as e:
            print(f"WebSocket error: {e}")
        finally:
            self.websockets.discard(ws)
            print(f"✗ WebSocket client disconnected (remaining: {len(self.websockets)})")
            
        return ws
    
    async def stream_loop(self, ws):
        """Stream video frames to client"""
        target_fps = 60
        frame_interval = 1.0 / target_fps
        
        while self.is_simulating and ws in self.websockets:
            start_time = time.time()
            
            # Step and render
            self.renderer.step()
            frame_data = self.renderer.render()
            
            if frame_data:
                # Send frame
                frame_b64 = base64.b64encode(frame_data).decode('utf-8')
                await ws.send_json({
                    'type': 'frame',
                    'data': frame_b64,
                    'fps': self.renderer.fps
                })
            
            # Maintain FPS
            elapsed = time.time() - start_time
            if elapsed < frame_interval:
                await asyncio.sleep(frame_interval - elapsed)
    
    async def load_model_handler(self, request):
        """Load a model for Python rendering"""
        try:
            data = await request.json()
            model_name = data.get('model', '')
            xml_file = data.get('file', '')
            
            model_path = self.models_dir / model_name / xml_file
            
            if not model_path.exists():
                return web.json_response({
                    'success': False,
                    'error': f'Model not found: {model_path}'
                }, status=404)
            
            success = self.renderer.load_model(str(model_path))
            
            return web.json_response({
                'success': success,
                'model': model_name,
                'file': xml_file
            })
            
        except Exception as e:
            return web.json_response({
                'success': False,
                'error': str(e)
            }, status=500)
    
    async def control_handler(self, request):
        """Handle simulation control"""
        try:
            data = await request.json()
            command = data.get('command', '')
            
            if command == 'start':
                self.is_simulating = True
            elif command == 'stop':
                self.is_simulating = False
            elif command == 'reset':
                self.renderer.reset()
            else:
                return web.json_response({'success': False, 'error': 'Unknown command'}, status=400)
            
            return web.json_response({'success': True, 'command': command})
            
        except Exception as e:
            return web.json_response({'success': False, 'error': str(e)}, status=500)
    
    async def status_handler(self, request):
        """Return server status"""
        return web.json_response({
            'running': True,
            'simulating': self.is_simulating,
            'model_loaded': self.renderer.model is not None,
            'clients': len(self.websockets),
            'fps': self.renderer.fps,
            'models_dir': str(self.models_dir)
        })
    
    def run(self, host='localhost', port=8001):
        """Start the server"""
        # Clear console (works on Windows, Linux, Mac)
        os.system('cls' if os.name == 'nt' else 'clear')
        
        print("=" * 60)
        print("  🤖 MuJoCo Server for Windows/Linux/Mac")
        print("=" * 60)
        print(f"  Models Directory: {self.models_dir}")
        
        # Check models directory
        if self.models_dir.exists():
            model_count = len([d for d in self.models_dir.iterdir() if d.is_dir() and not d.name.startswith('.')])
            print(f"  Models Found:     {model_count} models")
            if model_count == 0:
                print(f"  ⚠️  No models found! Add models to:")
                print(f"     {self.models_dir}")
        else:
            print(f"  ⚠️  Models directory does not exist!")
            print(f"     Creating: {self.models_dir}")
            self.models_dir.mkdir(parents=True, exist_ok=True)
        
        print(f"  Server Address:   http://{host}:{port}")
        print("=" * 60)
        print()
        print("  📌 Quick Links:")
        print(f"     Main Page:    http://{host}:{port}/")
        print(f"     Model Viewer: http://{host}:{port}/mujoco_xml_loader_vfs.html")
        print()
        print("  Press Ctrl+C to stop the server")
        print("=" * 60)
        
        # Run the server
        web.run_app(self.app, host=host, port=port, print=None)


def main():
    """Main entry point"""
    parser = argparse.ArgumentParser(
        description='MuJoCo Server - Single Python server for models and rendering',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  python mujoco_server.py                                      # Use default MuJoCo Menagerie
  python mujoco_server.py --port 8080                          # Use different port
  python mujoco_server.py --host 0.0.0.0                       # Allow external connections
  python mujoco_server.py --models /path/to/mujoco_menagerie   # Specify models directory
        """
    )
    
    parser.add_argument('--host', default='localhost', 
                        help='Server host (default: localhost)')
    parser.add_argument('--port', type=int, default=8001, 
                        help='Server port (default: 8001)')
    parser.add_argument('--models', default=None,
                        help='Models directory path')
    
    args = parser.parse_args()
    
    # Create and run server
    server = MuJoCoServer(models_dir=args.models)
    
    try:
        server.run(host=args.host, port=args.port)
    except KeyboardInterrupt:
        print("\n\n✓ Server stopped gracefully")
    except Exception as e:
        print(f"\n✗ Server error: {e}")
        sys.exit(1)


if __name__ == '__main__':
    main()
