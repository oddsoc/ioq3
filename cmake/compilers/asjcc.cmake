# asjcc compiler specific settings

if(NOT CMAKE_C_COMPILER_ID STREQUAL "asjcc")
    return()
endif()

include(utils/arch)

if(ARCH STREQUAL "x86_64")
    # It has no inline assembly, so this has the functions which need it
    enable_language(ASM)

    set(ASM_SOURCES ${SOURCE_DIR}/asm/x86_64.S)

    # SDL_endian.h has inline assembly for x86-64, with no way to turn it off. Only
    # the byte order is needed from it, so this gives that and leaves out the rest.
    #
    # SDL_cpuinfo.h might include <immintrin.h>, which is part of GCC and Clang
    set(SDL_COMPILER_DEFINITIONS SDL_DISABLE_IMMINTRIN_H SDL_endian_h_
        SDL_LIL_ENDIAN=1234 SDL_BIG_ENDIAN=4321 SDL_BYTEORDER=SDL_LIL_ENDIAN)
    list(APPEND CLIENT_DEFINITIONS ${SDL_COMPILER_DEFINITIONS})
    list(APPEND RENDERER_DEFINITIONS ${SDL_COMPILER_DEFINITIONS})
endif()
