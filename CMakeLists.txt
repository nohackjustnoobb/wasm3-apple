cmake_minimum_required(VERSION 3.15)
project(wasm3-apple LANGUAGES C)

# Build the upstream library target without configuring the command-line app.
set(BUILD_WASI none)
add_subdirectory("${WASM3_SOURCE_DIR}/source" wasm3)

# Physical iOS devices can reject the guarded-memory address space reservation.
# tvOS and watchOS lack sigaltstack. Use explicit memory bounds checks on these targets.
if(CMAKE_C_COMPILER_TARGET MATCHES "-apple-ios[0-9.]*$" OR
   CMAKE_C_COMPILER_TARGET MATCHES "-apple-(tvos|watchos)")
    target_compile_definitions(m3 PRIVATE d_m3GuardedMemory=0)
endif()
