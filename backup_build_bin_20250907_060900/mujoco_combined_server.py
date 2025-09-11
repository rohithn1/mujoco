#!/usr/bin/env python3
"""
Combined MuJoCo Model Server and Renderer
Serves models via HTTP and renders with MuJoCo Python via WebSocket
"""

import asyncio
import base64
import json
import io
import os
import time
from pathlib import Path
from typing import Optional
import numpy as np
import mimetypes

# Web server imports
from aiohttp import web
from aiohttp_cors import setup as cors_setup, ResourceOptions
import aiohttp_cors

# MuJoCo imports
try:
    import mujoco
    import mujoco.viewer
except ImportError:
    print("ERROR: mujoco-py not installed. Install with: pip install mujoco")
    exit(1)

# Image processing
try:
    from PIL import Image
except ImportError:
    print("ERROR: PIL not installed. Install with: pip install pillow")
    exit(1)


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
            
            print(f"Model loaded: {xml_path}")
            print(f"  Bodies: {self.model.nbody}")
            print(f"  Joints: {self.model.njnt}")
            print(f"  Actuators: {self.model.nu}")
            
            return True
        except Exception as e:
            print(f"Error loading model: {e}")
            return False
    
    def step(self):
        """Step the simulation forward"""
        if self.model and self.data:
            mujoco.mj_step(self.model, self.data)
    
    def render(self) -> Optional[bytes]:
        """Render current frame and return as JPEG bytes"""
        if not self.model or not self.data:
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
            
            # Add FPS overlay
            self.frame_count += 1
            current_time = time.time()
            if current_time - self.last_frame_time > 1.0:
                self.fps = self.frame_count / (current_time - self.last_frame_time)
                self.frame_count = 0
                self.last_frame_time = current_time
            
            # Convert to JPEG bytes
            buffer = io.BytesIO()
            image.save(buffer, format='JPEG', quality=85)
            return buffer.getvalue()
            
        except Exception as e:
            print(f"Render error: {e}")
            return None
    
    def set_camera(self, distance: float, azimuth: float, elevation: float):
        """Update camera position"""
        if self.camera:
            self.camera.distance = distance
            self.camera.azimuth = azimuth
            self.camera.elevation = elevation
    
    def reset(self):
        """Reset simulation to initial state"""
        if self.model and self.data:
            mujoco.mj_resetData(self.model, self.data)


class CombinedServer:
    """Combined HTTP model server and WebSocket renderer"""
    
    def __init__(self, models_dir: str, renderer: MuJoCoRenderer):
        self.models_dir = Path(models_dir)
        self.renderer = renderer
        self.app = web.Application()
        self.websockets = set()
        self.is_simulating = False
        self.setup_routes()
        self.setup_cors()
        
    def setup_routes(self):
        """Setup all HTTP and WebSocket routes"""
        # Model serving routes
        self.app.router.add_get('/', self.index_handler)
        self.app.router.add_get('/models', self.list_models_handler)
        self.app.router.add_get('/models/{model_name}', self.list_model_files_handler)
        self.app.router.add_get('/models/{model_name}/{file_path:.*}', self.serve_model_file_handler)
        
        # HTML viewer routes
        self.app.router.add_get('/mujoco_xml_loader_vfs.html', self.serve_viewer_handler)
        self.app.router.add_get('/{filename:.+\\.html}', self.serve_html_handler)
        
        # WebSocket and control routes
        self.app.router.add_get('/ws', self.websocket_handler)
        self.app.router.add_post('/load_model', self.load_model_handler)
        self.app.router.add_post('/control', self.control_handler)
        self.app.router.add_get('/status', self.status_handler)
        
    def setup_cors(self):
        """Setup CORS for all routes"""
        cors = aiohttp_cors.setup(self.app, defaults={
            "*": ResourceOptions(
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
        return web.Response(text="""
        <!DOCTYPE html>
        <html>
        <head>
            <title>MuJoCo Combined Server</title>
            <style>
                body { font-family: Arial; padding: 20px; background: #1a1a1a; color: #fff; }
                h1 { color: #667eea; }
                a { color: #764ba2; text-decoration: none; }
                a:hover { text-decoration: underline; }
                .status { padding: 10px; background: #2a2a2a; border-radius: 5px; margin: 10px 0; }
            </style>
        </head>
        <body>
            <h1>🤖 MuJoCo Combined Server</h1>
            <div class="status">
                <h2>Available Endpoints:</h2>
                <ul>
                    <li><a href="/mujoco_xml_loader_vfs.html">MuJoCo Model Viewer</a></li>
                    <li><a href="/models">List Models (API)</a></li>
                    <li><a href="/status">Server Status</a></li>
                    <li>WebSocket: ws://localhost:8001/ws</li>
                </ul>
            </div>
        </body>
        </html>
        """, content_type='text/html')
    
    async def list_models_handler(self, request):
        """List available models"""
        models = []
        if self.models_dir.exists():
            for model_dir in self.models_dir.iterdir():
                if model_dir.is_dir() and not model_dir.name.startswith('.'):
                    models.append(model_dir.name)
        
        return web.json_response({'models': sorted(models)})
    
    async def list_model_files_handler(self, request):
        """List files in a specific model directory"""
        model_name = request.match_info['model_name']
        model_path = self.models_dir / model_name
        
        if not model_path.exists() or not model_path.is_dir():
            return web.json_response({'error': 'Model not found'}, status=404)
        
        files = []
        for file_path in model_path.rglob('*'):
            if file_path.is_file() and not file_path.name.startswith('.'):
                relative_path = file_path.relative_to(model_path)
                files.append(str(relative_path))
        
        # Separate XML files and assets
        xml_files = [f for f in files if f.endswith('.xml')]
        assets = [f for f in files if not f.endswith('.xml')]
        
        return web.json_response({
            'model': model_name,
            'xml_files': sorted(xml_files),
            'assets': sorted(assets)
        })
    
    async def serve_model_file_handler(self, request):
        """Serve a specific model file"""
        model_name = request.match_info['model_name']
        file_path = request.match_info['file_path']
        
        full_path = self.models_dir / model_name / file_path
        
        if not full_path.exists() or not full_path.is_file():
            return web.Response(text='File not found', status=404)
        
        # Determine content type
        content_type, _ = mimetypes.guess_type(str(full_path))
        if content_type is None:
            if full_path.suffix == '.xml':
                content_type = 'application/xml'
            elif full_path.suffix == '.stl':
                content_type = 'model/stl'
            elif full_path.suffix == '.obj':
                content_type = 'model/obj'
            else:
                content_type = 'application/octet-stream'
        
        # Read and serve file
        try:
            if 'text' in content_type or 'xml' in content_type:
                with open(full_path, 'r') as f:
                    content = f.read()
                return web.Response(text=content, content_type=content_type)
            else:
                with open(full_path, 'rb') as f:
                    content = f.read()
                return web.Response(body=content, content_type=content_type)
        except Exception as e:
            return web.Response(text=f'Error reading file: {e}', status=500)
    
    async def serve_viewer_handler(self, request):
        """Serve the main viewer HTML"""
        viewer_path = Path(__file__).parent / 'mujoco_xml_loader_vfs.html'
        if viewer_path.exists():
            with open(viewer_path, 'r') as f:
                content = f.read()
            return web.Response(text=content, content_type='text/html')
        else:
            return web.Response(text='Viewer not found', status=404)
    
    async def serve_html_handler(self, request):
        """Serve other HTML files"""
        filename = request.match_info['filename']
        file_path = Path(__file__).parent / filename
        
        if file_path.exists() and file_path.suffix == '.html':
            with open(file_path, 'r') as f:
                content = f.read()
            return web.Response(text=content, content_type='text/html')
        else:
            return web.Response(text='File not found', status=404)
    
    async def websocket_handler(self, request):
        """Handle WebSocket connections for video streaming"""
        ws = web.WebSocketResponse()
        await ws.prepare(request)
        self.websockets.add(ws)
        
        try:
            async for msg in ws:
                if msg.type == web.WSMsgType.TEXT:
                    data = json.loads(msg.data)
                    
                    if data.get('command') == 'start_stream':
                        self.is_simulating = True
                        asyncio.create_task(self.stream_loop(ws))
                    
                    elif data.get('command') == 'stop_stream':
                        self.is_simulating = False
                    
                    elif data.get('command') == 'camera':
                        self.renderer.set_camera(
                            data.get('distance', 2.0),
                            data.get('azimuth', 135),
                            data.get('elevation', -20)
                        )
                        
                elif msg.type == web.WSMsgType.ERROR:
                    print(f'WebSocket error: {ws.exception()}')
                    
        except Exception as e:
            print(f"WebSocket handler error: {e}")
        finally:
            self.websockets.discard(ws)
            
        return ws
    
    async def stream_loop(self, ws):
        """Stream video frames to WebSocket client"""
        target_fps = 60
        frame_interval = 1.0 / target_fps
        
        while self.is_simulating and ws in self.websockets:
            start_time = time.time()
            
            # Step simulation
            self.renderer.step()
            
            # Render frame
            frame_data = self.renderer.render()
            
            if frame_data:
                # Send frame as base64
                frame_b64 = base64.b64encode(frame_data).decode('utf-8')
                await ws.send_json({
                    'type': 'frame',
                    'data': frame_b64,
                    'fps': self.renderer.fps,
                    'timestamp': time.time()
                })
            
            # Maintain target FPS
            elapsed = time.time() - start_time
            if elapsed < frame_interval:
                await asyncio.sleep(frame_interval - elapsed)
    
    async def load_model_handler(self, request):
        """Handle model loading requests for Python renderer"""
        try:
            data = await request.json()
            model_name = data.get('model', '')
            xml_file = data.get('file', 'model.xml')
            
            # Construct path to model
            model_path = self.models_dir / model_name / xml_file
            
            if not model_path.exists():
                return web.json_response({
                    'success': False,
                    'error': f'Model not found: {model_path}'
                }, status=404)
            
            # Load the model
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
        """Handle simulation control commands"""
        try:
            data = await request.json()
            command = data.get('command', '')
            
            if command == 'reset':
                self.renderer.reset()
                return web.json_response({'success': True, 'command': 'reset'})
            
            elif command == 'start':
                self.is_simulating = True
                return web.json_response({'success': True, 'command': 'start'})
            
            elif command == 'stop':
                self.is_simulating = False
                return web.json_response({'success': True, 'command': 'stop'})
            
            else:
                return web.json_response({
                    'success': False,
                    'error': f'Unknown command: {command}'
                }, status=400)
                
        except Exception as e:
            return web.json_response({
                'success': False,
                'error': str(e)
            }, status=500)
    
    async def status_handler(self, request):
        """Return server status"""
        return web.json_response({
            'running': True,
            'simulating': self.is_simulating,
            'model_loaded': self.renderer.model is not None,
            'connected_clients': len(self.websockets),
            'fps': self.renderer.fps,
            'models_dir': str(self.models_dir),
            'models_available': len(list(self.models_dir.iterdir())) if self.models_dir.exists() else 0
        })
    
    def run(self, host='0.0.0.0', port=8001):
        """Start the server"""
        print(f"Starting MuJoCo Combined Server on {host}:{port}")
        print(f"Models directory: {self.models_dir}")
        print(f"")
        print(f"Available endpoints:")
        print(f"  Web Interface:  http://{host}:{port}/")
        print(f"  Model Viewer:   http://{host}:{port}/mujoco_xml_loader_vfs.html")
        print(f"  WebSocket:      ws://{host}:{port}/ws")
        print(f"  API Status:     http://{host}:{port}/status")
        print(f"")
        print(f"Press Ctrl+C to stop the server")
        web.run_app(self.app, host=host, port=port)


def main():
    """Main entry point"""
    import argparse
    
    parser = argparse.ArgumentParser(description='MuJoCo Combined Server')
    parser.add_argument('--host', default='0.0.0.0', help='Server host')
    parser.add_argument('--port', type=int, default=8001, help='Server port')
    parser.add_argument('--models-dir', default='models', help='Models directory')
    parser.add_argument('--width', type=int, default=640, help='Render width')
    parser.add_argument('--height', type=int, default=480, help='Render height')
    
    args = parser.parse_args()
    
    # Check if models directory exists
    models_path = Path(args.models_dir)
    if not models_path.exists():
        print(f"Warning: Models directory '{models_path}' does not exist")
        print("Creating models directory...")
        models_path.mkdir(parents=True, exist_ok=True)
    
    # Create renderer and server
    renderer = MuJoCoRenderer(width=args.width, height=args.height)
    server = CombinedServer(models_dir=args.models_dir, renderer=renderer)
    
    # Run server
    server.run(host=args.host, port=args.port)


if __name__ == '__main__':
    main()
