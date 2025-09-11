# Fix for CORS and API Issues

## The Problem
You were getting:
1. CORS error when accessing from port 8000 to port 8001
2. 404 error on `/api/models` endpoint

## The Fix Applied

### 1. **Updated HTML** (`mujoco_xml_loader_vfs.html`)
- Changed `/api/models` → `/models`
- Auto-detects if served from same origin or different port
- Handles both array and object response formats

### 2. **Updated Server** (`mujoco_server.py`)
- Added legacy `/api/` endpoints for compatibility
- Returns models as array (not object)
- CORS is already enabled for all endpoints

## How to Use

### Option 1: Serve Everything from Port 8001 (Recommended)
```powershell
# Start server
python mujoco_server.py

# Access at
http://localhost:8001/mujoco_xml_loader_vfs.html
```
✅ No CORS issues - everything from same origin

### Option 2: Serve HTML from Different Port
If you must serve the HTML from port 8000:
```powershell
# Terminal 1: Start MuJoCo server
python mujoco_server.py  # Runs on 8001

# Terminal 2: Start your web server
python -m http.server 8000  # Or your server

# Access at
http://localhost:8000/mujoco_xml_loader_vfs.html
```
✅ CORS headers are set - should work across ports

## Test the Server

Run the test script to verify everything works:
```powershell
python test_server.py
```

Expected output:
```
Testing MuJoCo Server...
========================================
✓ Server Status: Running
  Models Dir: C:\path\to\models
✓ Found X models:
  - model1
  - model2
✓ CORS enabled
  Allow-Origin: *
========================================
Test complete!
```

## API Endpoints

The server now supports both old and new endpoints:

| Old (Legacy) | New | Description |
|--------------|-----|-------------|
| `/api/models` | `/models` | List all models |
| `/api/xml-files?model=X` | `/models/X` | List files in model |
| N/A | `/models/X/file.xml` | Get specific file |

## Troubleshooting

### Still Getting CORS Errors?
1. Clear browser cache (Ctrl+Shift+R)
2. Check browser console for the actual URL being fetched
3. Ensure server is running on correct port

### Models Not Loading?
1. Check models directory exists
2. Verify path in server output
3. Run `python test_server.py` to diagnose

### Wrong Port?
The HTML auto-detects if it's served from port 8001:
- If yes: Uses relative URLs (no CORS)
- If no: Uses `http://localhost:8001` (needs CORS)

## Summary

✅ **Server** handles both `/api/models` and `/models`
✅ **CORS** enabled on all endpoints
✅ **HTML** auto-detects correct server location
✅ **Works** from same origin or cross-origin

The easiest solution is to just use the server directly:
```
http://localhost:8001/mujoco_xml_loader_vfs.html
```

This avoids all CORS issues!
