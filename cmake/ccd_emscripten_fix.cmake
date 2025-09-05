# Custom fix for CCD library when building with Emscripten
# This file patches the CCD CMakeLists.txt to skip libm linking

# Check if we're building for WebAssembly (Emscripten)
if(CMAKE_SYSTEM_PROCESSOR STREQUAL "wasm32" OR CMAKE_CROSSCOMPILING_EMULATOR MATCHES "node")
  # Find the CCD source directory
  set(CCD_SOURCE_DIR "${CMAKE_CURRENT_BINARY_DIR}/_deps/ccd-src")
  set(CCD_CMAKE_FILE "${CCD_SOURCE_DIR}/src/CMakeLists.txt")
  
  # Check if the file exists and patch it
  if(EXISTS "${CCD_CMAKE_FILE}")
    message(STATUS "Patching CCD CMakeLists.txt for Emscripten...")
    
    # Read the file
    file(READ "${CCD_CMAKE_FILE}" CCD_CMAKE_CONTENT)
    
    # Replace the problematic line - use a more specific pattern
    string(REPLACE 
      "if(NOT WIN32)" 
      "if(NOT WIN32 AND NOT CMAKE_SYSTEM_PROCESSOR STREQUAL \"wasm32\")" 
      CCD_CMAKE_CONTENT 
      "${CCD_CMAKE_CONTENT}"
    )
    
    # Write the patched content back
    file(WRITE "${CCD_CMAKE_FILE}" "${CCD_CMAKE_CONTENT}")
    
    message(STATUS "CCD CMakeLists.txt patched successfully")
  else()
    message(WARNING "CCD CMakeLists.txt not found at ${CCD_CMAKE_FILE}")
  endif()
endif()
