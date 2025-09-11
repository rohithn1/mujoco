# Distributed under the OSI-approved BSD 3-Clause License.  See accompanying
# file Copyright.txt or https://cmake.org/licensing for details.

cmake_minimum_required(VERSION 3.5)

file(MAKE_DIRECTORY
  "/home/rohith/c/mujoco/build_wasm_render/_deps/tinyxml2-src"
  "/home/rohith/c/mujoco/build_wasm_render/_deps/tinyxml2-build"
  "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyxml2-subbuild/tinyxml2-populate-prefix"
  "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyxml2-subbuild/tinyxml2-populate-prefix/tmp"
  "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyxml2-subbuild/tinyxml2-populate-prefix/src/tinyxml2-populate-stamp"
  "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyxml2-subbuild/tinyxml2-populate-prefix/src"
  "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyxml2-subbuild/tinyxml2-populate-prefix/src/tinyxml2-populate-stamp"
)

set(configSubDirs )
foreach(subDir IN LISTS configSubDirs)
    file(MAKE_DIRECTORY "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyxml2-subbuild/tinyxml2-populate-prefix/src/tinyxml2-populate-stamp/${subDir}")
endforeach()
if(cfgdir)
  file(MAKE_DIRECTORY "/mnt/c/Users/Rohith/mujoco/build_wasm_render/_deps/tinyxml2-subbuild/tinyxml2-populate-prefix/src/tinyxml2-populate-stamp${cfgdir}") # cfgdir has leading slash
endif()
