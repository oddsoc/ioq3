# Builds with asjcc for the x86-64 Linux computer it's running on.
#
#   cmake -S . -B build --toolchain cmake/toolchains/x86_64-asjcc.cmake
#
# asjcc compiles all of the C. It can't link object files, so cc does that, and also
# assembles code/asm/x86_64.S. asjcc is found in $PATH, or CMAKE_C_COMPILER can say
# where it is.

if(NOT CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux" OR
        NOT CMAKE_HOST_SYSTEM_PROCESSOR STREQUAL "x86_64")
    message(FATAL_ERROR "This toolchain only works on x86-64 Linux")
endif()

set(ARCH x86_64)

if(NOT CMAKE_C_COMPILER)
    set(CMAKE_C_COMPILER asjcc)
endif()

find_program(ASJCC_LINKER cc REQUIRED)
set(CMAKE_ASM_COMPILER "${ASJCC_LINKER}")

# CMake doesn't know this compiler, so has to be told what its options are
set(CMAKE_C_COMPILER_ID asjcc)
set(CMAKE_C_COMPILER_ID_RUN TRUE)
set(CMAKE_C_COMPILER_FORCED TRUE)
set(CMAKE_C_ABI_COMPILED TRUE)
set(CMAKE_SIZEOF_VOID_P 8)
set(CMAKE_EXECUTABLE_FORMAT ELF)

# Debian and Ubuntu have libraries in a directory with this name, such as
# /usr/lib/x86_64-linux-gnu. It's empty for others
execute_process(COMMAND "${ASJCC_LINKER}" -print-multiarch
    OUTPUT_VARIABLE CMAKE_C_LIBRARY_ARCHITECTURE
    OUTPUT_STRIP_TRAILING_WHITESPACE ERROR_QUIET)
set(CMAKE_LIBRARY_ARCHITECTURE "${CMAKE_C_LIBRARY_ARCHITECTURE}")

# glibc's headers only have everything the engine uses if they're asked for it, and
# <alloca.h> only works with compilers which say they're GCC, so is left out
set(CMAKE_C_FLAGS_INIT "-D_DEFAULT_SOURCE -D_ALLOCA_H -Dalloca=__builtin_alloca")
set(CMAKE_C_FLAGS_DEBUG_INIT "-g")
set(CMAKE_C_FLAGS_RELEASE_INIT "-O2 -DNDEBUG")
set(CMAKE_C_FLAGS_RELWITHDEBINFO_INIT "-O2 -g -DNDEBUG")

set(CMAKE_C_COMPILE_OPTIONS_PIC "-fPIC")
set(CMAKE_C_COMPILE_OPTIONS_PIE "-pie")

set(CMAKE_C_COMPILE_OBJECT
    "<CMAKE_C_COMPILER> <DEFINES> <INCLUDES> <FLAGS> -c -o <OBJECT> <SOURCE>")

# The code for programs isn't position independent, but cc might expect it to be.
#
# asjcc has no -fvisibility=hidden. -Bsymbolic makes each library use its own
# functions, even if something else which is loaded has one with the same name
set(CMAKE_C_LINK_EXECUTABLE
    "\"${ASJCC_LINKER}\" -no-pie <CMAKE_C_LINK_FLAGS> <LINK_FLAGS> <OBJECTS> -o <TARGET> <LINK_LIBRARIES>")
set(CMAKE_C_CREATE_SHARED_LIBRARY
    "\"${ASJCC_LINKER}\" -shared -Wl,-Bsymbolic <LINK_FLAGS> -Wl,-soname,<TARGET_SONAME> -o <TARGET> <OBJECTS> <LINK_LIBRARIES>")
set(CMAKE_C_CREATE_SHARED_MODULE "${CMAKE_C_CREATE_SHARED_LIBRARY}")
