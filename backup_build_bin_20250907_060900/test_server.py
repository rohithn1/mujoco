#!/usr/bin/env python3
"""
Test script to verify MuJoCo server is working
"""

import requests
import json
import sys

def test_server(host='localhost', port=8001):
    base_url = f'http://{host}:{port}'
    
    print("Testing MuJoCo Server...")
    print("=" * 40)
    
    # Test 1: Server status
    try:
        response = requests.get(f'{base_url}/status')
        if response.status_code == 200:
            status = response.json()
            print("✓ Server Status: Running")
            print(f"  Models Dir: {status.get('models_dir', 'Unknown')}")
        else:
            print(f"✗ Server Status: Error {response.status_code}")
    except Exception as e:
        print(f"✗ Cannot connect to server: {e}")
        print("\nMake sure the server is running:")
        print("  python mujoco_server.py")
        return False
    
    # Test 2: List models
    try:
        response = requests.get(f'{base_url}/models')
        if response.status_code == 200:
            models = response.json()
            print(f"✓ Found {len(models)} models:")
            for model in models[:5]:  # Show first 5
                print(f"  - {model}")
            if len(models) > 5:
                print(f"  ... and {len(models)-5} more")
        else:
            print(f"✗ List Models: Error {response.status_code}")
    except Exception as e:
        print(f"✗ List Models: {e}")
    
    # Test 3: Check CORS headers
    try:
        response = requests.options(f'{base_url}/models')
        cors_headers = {
            'Access-Control-Allow-Origin': response.headers.get('Access-Control-Allow-Origin'),
            'Access-Control-Allow-Methods': response.headers.get('Access-Control-Allow-Methods'),
        }
        if cors_headers['Access-Control-Allow-Origin']:
            print("✓ CORS enabled")
            print(f"  Allow-Origin: {cors_headers['Access-Control-Allow-Origin']}")
        else:
            print("✗ CORS not configured")
    except Exception as e:
        print(f"✗ CORS check: {e}")
    
    print("=" * 40)
    print("Test complete!")
    return True

if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument('--host', default='localhost')
    parser.add_argument('--port', type=int, default=8001)
    args = parser.parse_args()
    
    success = test_server(args.host, args.port)
    sys.exit(0 if success else 1)
