#!/usr/bin/env python3
"""
Simple HTTP server for serving MuJoCo Menagerie models with CORS support.
This allows the browser to load STL/OBJ files from the local filesystem.
"""

import os
import sys
import json
from http.server import HTTPServer, SimpleHTTPRequestHandler
from urllib.parse import urlparse, parse_qs
import mimetypes

# Add MIME types for 3D model files
mimetypes.add_type('model/stl', '.stl')
mimetypes.add_type('model/stl', '.STL')
mimetypes.add_type('model/obj', '.obj')
mimetypes.add_type('model/obj', '.OBJ')
mimetypes.add_type('text/xml', '.xml')

MENAGERIE_BASE = '/home/rohith/c/squarecube/mujoco_menagerie'
PORT = 8001

class CORSRequestHandler(SimpleHTTPRequestHandler):
    """HTTP request handler with CORS support."""
    
    def end_headers(self):
        # Add CORS headers
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type')
        self.send_header('Cache-Control', 'no-cache')
        super().end_headers()
    
    def do_OPTIONS(self):
        """Handle preflight requests."""
        self.send_response(200)
        self.end_headers()
    
    def do_GET(self):
        """Handle GET requests."""
        parsed_path = urlparse(self.path)
        
        # API endpoint to list available models
        if parsed_path.path == '/api/models':
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            
            models = []
            if os.path.exists(MENAGERIE_BASE):
                for model_dir in os.listdir(MENAGERIE_BASE):
                    model_path = os.path.join(MENAGERIE_BASE, model_dir)
                    if os.path.isdir(model_path):
                        # Check for required files
                        has_scene = os.path.exists(os.path.join(model_path, 'scene.xml'))
                        has_assets = os.path.exists(os.path.join(model_path, 'assets'))
                        
                        if has_scene or has_assets:
                            models.append({
                                'name': model_dir,
                                'path': model_path,
                                'has_scene': has_scene,
                                'has_assets': has_assets
                            })
            
            self.wfile.write(json.dumps(models).encode())
            return
        
        # API endpoint to list XML files for a specific model
        elif parsed_path.path == '/api/xml-files':
            params = parse_qs(parsed_path.query)
            model = params.get('model', [''])[0]
            
            if not model:
                self.send_error(400, 'Model parameter required')
                return
            
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            
            xml_files = []
            model_path = os.path.join(MENAGERIE_BASE, model)
            
            if os.path.exists(model_path):
                for filename in os.listdir(model_path):
                    if filename.lower().endswith('.xml'):
                        xml_files.append({
                            'name': filename,
                            'url': f'/models/{model}/{filename}',
                            'displayName': filename.replace('.xml', '').replace('_', ' ').upper()
                        })
            
            self.wfile.write(json.dumps(xml_files).encode())
            return
        
        # API endpoint to list assets for a specific model
        elif parsed_path.path == '/api/assets':
            params = parse_qs(parsed_path.query)
            model = params.get('model', [''])[0]
            
            if not model:
                self.send_error(400, 'Model parameter required')
                return
            
            self.send_response(200)
            self.send_header('Content-Type', 'application/json')
            self.end_headers()
            
            assets = []
            assets_path = os.path.join(MENAGERIE_BASE, model, 'assets')
            
            if os.path.exists(assets_path):
                for filename in os.listdir(assets_path):
                    if filename.lower().endswith(('.stl', '.obj')):
                        assets.append({
                            'name': filename,
                            'url': f'/models/{model}/assets/{filename}',
                            'type': 'stl' if filename.lower().endswith('.stl') else 'obj'
                        })
            
            self.wfile.write(json.dumps(assets).encode())
            return
        
        # Serve model files
        elif parsed_path.path.startswith('/models/'):
            # Remove /models/ prefix and construct actual path
            relative_path = parsed_path.path[8:]  # Remove '/models/'
            actual_path = os.path.join(MENAGERIE_BASE, relative_path)
            
            if os.path.exists(actual_path) and os.path.isfile(actual_path):
                # Serve the file
                self.send_response(200)
                
                # Set appropriate content type
                if actual_path.lower().endswith('.stl'):
                    self.send_header('Content-Type', 'model/stl')
                elif actual_path.lower().endswith('.obj'):
                    self.send_header('Content-Type', 'model/obj')
                elif actual_path.lower().endswith('.xml'):
                    self.send_header('Content-Type', 'text/xml')
                else:
                    self.send_header('Content-Type', 'application/octet-stream')
                
                self.end_headers()
                
                with open(actual_path, 'rb') as f:
                    self.wfile.write(f.read())
                return
            else:
                self.send_error(404, 'File not found')
                return
        
        # Default: serve static files from current directory
        super().do_GET()

def main():
    """Start the server."""
    os.chdir('/home/rohith/c/mujoco/build/bin')
    
    server = HTTPServer(('0.0.0.0', PORT), CORSRequestHandler)
    print(f"🚀 Model server running on http://localhost:{PORT}")
    print(f"📁 Serving models from: {MENAGERIE_BASE}")
    print(f"📄 HTML files from: {os.getcwd()}")
    print("\nEndpoints:")
    print(f"  http://localhost:{PORT}/api/models - List available models")
    print(f"  http://localhost:{PORT}/api/assets?model=<name> - List model assets")
    print(f"  http://localhost:{PORT}/models/<model>/<file> - Get model file")
    print("\nPress Ctrl+C to stop the server")
    
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n\n✋ Server stopped")
        sys.exit(0)

if __name__ == '__main__':
    main()
