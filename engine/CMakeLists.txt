# ============================================================================
# CMakeLists.txt - how to build the engine (with CMake)
# ============================================================================
#
#   cmake -S engine -B engine/build -G "Visual Studio 17 2022" -A x64
#   cmake --build engine/build --config Release
#
# CMake reads this file and generates the real build files for your
# compiler (here: Visual Studio 2022).

cmake_minimum_required(VERSION 3.20)

# The project name + the languages we use (C for miniaudio, C++ for us).
project(orbit_engine LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# The engine = a shared library (DLL), because Flutter must load it at runtime.
#   orbit.cpp              our code
#   bpm.cpp                tempo analysis
#   miniaudio.c            the audio backend (already written for us)
add_library(orbit_engine SHARED
    src/orbit.cpp
    src/bpm.cpp
    src/player.cpp
    vendor/miniaudio/miniaudio.c
)

# Where the compiler looks for headers:
#   include/         -> orbit.h is PUBLIC (users of the DLL need it)
#   vendor/miniaudio -> miniaudio.h is PRIVATE (an implementation detail)
target_include_directories(orbit_engine
    PUBLIC include
    PRIVATE vendor/miniaudio
)

# Tells orbit.h we are building the DLL (so functions are exported, not imported).
target_compile_definitions(orbit_engine PRIVATE ORBIT_BUILD)

# Warnings: /W4 on MSVC, -Wall -Wextra elsewhere. Free bug-finding.
if (MSVC)
    target_compile_options(orbit_engine PRIVATE /W4)
else()
    target_compile_options(orbit_engine PRIVATE -Wall -Wextra)
endif()

# A small test program that uses the DLL (can't build without it).
add_executable(engine_test tests/engine_test.cpp)
target_link_libraries(engine_test PRIVATE orbit_engine)

# Checks queue playback + crossfade (silent).
add_executable(player_test tests/player_test.cpp)
target_link_libraries(player_test PRIVATE orbit_engine)
