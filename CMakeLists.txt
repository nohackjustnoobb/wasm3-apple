cmake_minimum_required(VERSION 3.15)
project(wasm3-apple LANGUAGES C)

# Build the upstream library target without configuring the command-line app.
set(BUILD_WASI none)
add_subdirectory("${WASM3_SOURCE_DIR}/source" wasm3)

# tvOS and watchOS lack sigaltstack. Use Wasm3's explicit memory bounds checks.
if(CMAKE_C_COMPILER_TARGET MATCHES "-apple-(tvos|watchos)")
    target_compile_definitions(m3 PRIVATE d_m3GuardedMemory=0)
endif()
