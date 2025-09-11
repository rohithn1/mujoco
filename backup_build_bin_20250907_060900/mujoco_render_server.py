#!/usr/bin/env python3
"""
MuJoCo Python Rendering Server
Renders MuJoCo simulations and streams video to web client
"""

import asyncio
import base64
import json
import io
import time
from pathlib import Path
from typing import Optional
import numpy as np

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
    import cv2
except ImportError:
    print("ERROR: Required packages not installed. Install with: pip install pillow opencv-python")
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


class StreamingServer:
    """WebSocket server for streaming MuJoCo renders"""
    
    def __init__(self, renderer: MuJoCoRenderer):
        self.renderer = renderer
        self.app = web.Application()
        self.websockets = set()
        self.is_simulating = False
        self.setup_routes()
        self.setup_cors()
        
    def setup_routes(self):
        """Setup HTTP and WebSocket routes"""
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
        """Handle model loading requests"""
        try:
            data = await request.json()
            model_name = data.get('model', '')
            xml_file = data.get('file', 'model.xml')
            
            # Construct path to model
            model_path = Path(__file__).parent / 'models' / model_name / xml_file
            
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
            'fps': self.renderer.fps
        })
    
    def run(self, host='0.0.0.0', port=8002):
        """Start the server"""
        print(f"Starting MuJoCo render server on {host}:{port}")
        print(f"WebSocket endpoint: ws://{host}:{port}/ws")
        print(f"Status endpoint: http://{host}:{port}/status")
        web.run_app(self.app, host=host, port=port)


def main():
    """Main entry point"""
    import argparse
    
    parser = argparse.ArgumentParser(description='MuJoCo Rendering Server')
    parser.add_argument('--host', default='0.0.0.0', help='Server host')
    parser.add_argument('--port', type=int, default=8002, help='Server port')
    parser.add_argument('--width', type=int, default=640, help='Render width')
    parser.add_argument('--height', type=int, default=480, help='Render height')
    
    args = parser.parse_args()
    
    # Create renderer and server
    renderer = MuJoCoRenderer(width=args.width, height=args.height)
    server = StreamingServer(renderer)
    
    # Run server
    server.run(host=args.host, port=args.port)


if __name__ == '__main__':
    main()
