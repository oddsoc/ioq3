# Builds with asjcc for CheriBSD on 64-bit RISC-V, with every pointer a capability.
#
#   cmake -S . -B build --toolchain cmake/toolchains/cheribsd-asjcc.cmake \
#       -DCMAKE_SYSROOT=<where CheriBSD's headers and libraries are>
#
# asjcc compiles, and the clang and lld for CHERI's RVY extension link. They're
# found in $PATH, or CMAKE_C_COMPILER and CHERI_CLANG can say where they are.

set(CMAKE_SYSTEM_NAME FreeBSD)
set(CMAKE_SYSTEM_PROCESSOR riscv64y)
set(ARCH riscv64y)

# CMake runs this file again for each of its own checks, with only these variables
list(APPEND CMAKE_TRY_COMPILE_PLATFORM_VARIABLES CHERI_CLANG)

if(NOT CMAKE_SYSROOT)
    message(FATAL_ERROR "CMAKE_SYSROOT has to be where CheriBSD is installed")
endif()

if(NOT CMAKE_C_COMPILER)
    set(CMAKE_C_COMPILER asjcc)
endif()

find_program(CHERI_CLANG clang REQUIRED)

# CMake doesn't know this compiler, so has to be told what its options are
set(CMAKE_C_COMPILER_ID asjcc)
set(CMAKE_C_COMPILER_ID_RUN TRUE)
set(CMAKE_C_COMPILER_FORCED TRUE)
set(CMAKE_C_ABI_COMPILED TRUE)
set(CMAKE_SIZEOF_VOID_P 16)

# CheriBSD's <stdlib.h> only has alloca for compilers which say they're GCC.
#
# The inline functions in its <ctype.h> use a thread-local variable. Each library with
# one needs some of a small amount of space, which isn't always given back when it's
# closed, and only about four fit. The renderers and game libraries are opened with
# dlopen, so they call a function in the C library to get the same thing. There's
# also _DONT_USE_CTYPE_INLINE_, but the headers don't compile with it
set(CMAKE_C_FLAGS_INIT "-Dalloca=__builtin_alloca -D__RUNETYPE_INTERNAL --target=riscv64y-unknown-freebsd --sysroot=${CMAKE_SYSROOT}")
set(CMAKE_C_FLAGS_RELEASE_INIT "-O2 -DNDEBUG")
set(CMAKE_C_FLAGS_RELWITHDEBINFO_INIT "-O2 -DNDEBUG")

# A library has to find thread-local variables differently from a program. The code for
# a program can be loaded anywhere without an option
set(CMAKE_C_COMPILE_OPTIONS_PIC "-fPIC")
set(CMAKE_C_COMPILE_OPTIONS_PIE "")

set(CMAKE_C_COMPILE_OBJECT
    "<CMAKE_C_COMPILER> <DEFINES> <INCLUDES> <FLAGS> -c -o <OBJECT> <SOURCE>")

set(CHERI_LINK "\"${CHERI_CLANG}\" --target=riscv64-unknown-freebsd15 \
-march=rv64y0p910mafdc -menable-experimental-extensions -mabi=l64pc128d \
-fuse-ld=lld --sysroot=${CMAKE_SYSROOT}")
set(CMAKE_C_LINK_EXECUTABLE
    "${CHERI_LINK} <CMAKE_C_LINK_FLAGS> <LINK_FLAGS> <OBJECTS> -o <TARGET> <LINK_LIBRARIES>")
set(CMAKE_C_CREATE_SHARED_LIBRARY
    "${CHERI_LINK} -shared <LINK_FLAGS> -Wl,-soname,<TARGET_SONAME> -o <TARGET> <OBJECTS> <LINK_LIBRARIES>")
set(CMAKE_C_CREATE_SHARED_MODULE "${CMAKE_C_CREATE_SHARED_LIBRARY}")

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)
