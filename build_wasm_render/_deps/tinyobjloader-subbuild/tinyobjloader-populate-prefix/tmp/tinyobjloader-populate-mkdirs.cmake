# Distributed under the OSI-approved BSD 3-Clause License.  See accompanying
# file Copyright.txt or https://cmake.org/licensing for details.

cmake_minimum_required(VERSION 3.5)

file(MAKE_DIRECTORY
  "/home/rohith/c/mujoco/build_wasm_render/_deps/tinyobjloader-src"
  "/home/rohith/c/mujoco/build_wasm_render/_deps/tinyobjloader-build"
  "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyobjloader-subbuild/tinyobjloader-populate-prefix"
  "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyobjloader-subbuild/tinyobjloader-populate-prefix/tmp"
  "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyobjloader-subbuild/tinyobjloader-populate-prefix/src/tinyobjloader-populate-stamp"
  "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyobjloader-subbuild/tinyobjloader-populate-prefix/src"
  "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyobjloader-subbuild/tinyobjloader-populate-prefix/src/tinyobjloader-populate-stamp"
)

set(configSubDirs )
foreach(subDir IN LISTS configSubDirs)
    file(MAKE_DIRECTORY "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyobjloader-subbuild/tinyobjloader-populate-prefix/src/tinyobjloader-populate-stamp/${subDir}")
endforeach()
if(cfgdir)
  file(MAKE_DIRECTORY "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyobjloader-subbuild/tinyobjloader-populate-prefix/src/tinyobjloader-populate-stamp${cfgdir}") # cfgdir has leading slash
endif()
